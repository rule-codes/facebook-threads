import Byte
import Facebook_Threads
import HTTP
import HTTP_Client
import IETF_RFC_9110
import Synchronization
import Testing

@Suite
struct `Facebook.Threads.Client Tests` {
    struct Seen: Equatable {
        var method: String
        var address: String
        var authorization: String?
        var body: String
    }

    typealias Reply = (part: String, status: Int, body: String)

    /// Threads as a list of answers: each request is recorded and gets the first answer left whose part its address holds.
    final class Wire: Sendable {
        let seen = Mutex<[Seen]>([])
        let answers: Mutex<[Reply]>

        init(_ answers: [Reply]) {
            self.answers = Mutex(answers)
        }

        var client: Facebook.Threads.Client {
            let http = HTTP.Client { [self] request throws(HTTP.Client.Error) in
                let address = request.target.reference ?? ""
                let authorization = request.headers.first { $0.name.description.lowercased() == "authorization" }?.value.description
                let body = String(decoding: (request.content ?? []).map(\.bitPattern), as: UTF8.self)
                seen.withLock { $0.append(Seen(method: "\(request.method)", address: address, authorization: authorization, body: body)) }
                let answer = answers.withLock { answers -> Reply? in
                    guard let index = answers.firstIndex(where: { address.contains($0.part) }) else { return nil }
                    return answers.remove(at: index)
                }
                guard let answer else { throw .unreachable }
                return IETF.RFC.`9110`.Message.Response(status: .init(answer.status), headers: .init([]), content: answer.body.utf8.map { Byte($0) })
            }
            return Facebook.Threads.Client(client: http, credential: .init(id: "app id", secret: "invented"))
        }

        var all: [Seen] { seen.withLock { $0 } }
    }

    static let unknown = #"{"error":{"message":"Unsupported get request.","type":"THApiException","code":100,"error_subcode":33}}"#

    @Test
    func `the consent address names the scopes and carries the state`() {
        let address = Wire([]).client.consent(state: "s 1", redirect: "https://site.example/back", scopes: ["threads_basic", "threads_content_publish"])
        #expect(
            address
                == "https://threads.com/oauth/authorize?client_id=app%20id&redirect_uri=https%3A%2F%2Fsite.example%2Fback&scope=threads_basic%2Cthreads_content_publish&response_type=code&state=s%201"
        )
    }

    @Test
    func `a code is posted without its trailing mark, and the token is exchanged and refreshed by GET`() async throws {
        let wire = Wire([
            ("oauth/access_token", 200, #"{"access_token":"short","user_id":17841400000000001}"#),
            ("/access_token?", 200, #"{"access_token":"long","token_type":"bearer","expires_in":5183944}"#),
            ("refresh_access_token", 200, #"{"access_token":"newer","token_type":"bearer","expires_in":5183944}"#),
        ])
        let client = wire.client
        #expect(try await client.token(code: "c0de#_", redirect: "https://site.example/back") == .init(access: "short"))
        #expect(try await client.token(exchanging: "short") == .init(access: "long", lifetime: 5_183_944))
        #expect(try await client.token(refreshing: "long") == .init(access: "newer", lifetime: 5_183_944))
        let seen = wire.all
        #expect(seen[0].method == "POST")
        #expect(seen[0].address == "https://graph.threads.com/oauth/access_token")
        #expect(
            seen[0].body
                == "client_id=app%20id&client_secret=invented&code=c0de&grant_type=authorization_code&redirect_uri=https%3A%2F%2Fsite.example%2Fback"
        )
        #expect(seen[1].method == "GET")
        #expect(seen[1].address == "https://graph.threads.com/access_token?grant_type=th_exchange_token&client_secret=invented&access_token=short")
        #expect(seen[2].address == "https://graph.threads.com/refresh_access_token?grant_type=th_refresh_token&access_token=long")
    }

    @Test
    func `the profile's id is read as a string, with the token in the header`() async throws {
        let wire = Wire([("/me?fields=id,username", 200, #"{"id":"25000000000000001","username":"lantern"}"#)])
        #expect(try await wire.client.me(access: "long") == .init(id: "25000000000000001", username: "lantern"))
        #expect(wire.all.first?.authorization == "Bearer long")
        #expect(wire.all.first?.address == "https://graph.threads.com/v1.0/me?fields=id,username")
    }

    @Test
    func `a refusal keeps Threads' code, subcode and message`() async throws {
        let wire = Wire([("/me", 400, #"{"error":{"message":"Invalid OAuth access token.","type":"OAuthException","code":190}}"#)])
        await #expect(throws: Facebook.Threads.Client.Error.refused(.init(status: 400, code: 190, message: "Invalid OAuth access token."))) {
            try await wire.client.me(access: "old")
        }
    }

    @Test
    func `a video is posted through a container, and the post gives its address`() async throws {
        let wire = Wire([
            ("/7/threads", 200, #"{"id":"55"}"#),
            ("/55?fields=id,status,error_message", 200, #"{"id":"55","status":"FINISHED"}"#),
            ("/7/threads_publish", 200, #"{"id":"88"}"#),
            ("/88?fields=id,permalink", 200, #"{"id":"88","permalink":"https://www.threads.com/@lantern/post/abc"}"#),
        ])
        let client = wire.client
        let container = try await client.container(video: "https://bucket.example/film?signed=1", text: "A lantern & a kite.", on: "7", access: "long")
        #expect(container == "55")
        #expect(try await client.container(container, access: "long") == .init(id: "55", status: "FINISHED"))
        #expect(try await client.publish(container, on: "7", access: "long") == "88")
        #expect(try await client.post("88", access: "long") == .init(id: "88", permalink: "https://www.threads.com/@lantern/post/abc"))
        let seen = wire.all
        #expect(seen[0].address == "https://graph.threads.com/v1.0/7/threads")
        #expect(seen[0].body == "media_type=VIDEO&video_url=https%3A%2F%2Fbucket.example%2Ffilm%3Fsigned%3D1&text=A%20lantern%20%26%20a%20kite.")
        #expect(seen[2].body == "creation_id=55")
        #expect(seen.allSatisfy { $0.authorization == "Bearer long" })
    }

    @Test
    func `a container that failed keeps its message, and one Threads does not know is nil`() async throws {
        let wire = Wire([
            ("/55?fields", 200, #"{"id":"55","status":"ERROR","error_message":"The video could not be fetched."}"#),
            ("/56?fields", 400, Self.unknown),
            ("/88?fields", 400, Self.unknown),
        ])
        let client = wire.client
        #expect(try await client.container("55", access: "long") == .init(id: "55", status: "ERROR", reason: "The video could not be fetched."))
        #expect(try await client.container("56", access: "long") == nil)
        #expect(try await client.post("88", access: "long") == nil)
    }
}
