import Byte
public import HTTP
public import HTTP_Client
import IETF_RFC_8259
import IETF_RFC_9110

extension Facebook.Threads {
    /// The Threads API for one Threads app, over an HTTP client. It keeps nothing between calls.
    // UNFROZEN: a client that gains settings, such as the API version, as the Threads API grows.
    public struct Client: Sendable {
        public let client: HTTP.Client
        public let credential: Credential

        public init(client: HTTP.Client, credential: Credential) {
            self.client = client
            self.credential = credential
        }
    }
}

extension Facebook.Threads.Client {
    public static let version = "v1.0"
    public static let consent = "https://threads.com/oauth/authorize"
    public static let host = "https://graph.threads.com"
    public static let api = host + "/" + version
}

extension Facebook.Threads.Client {
    /// The address where a person signs in with Threads and grants `scopes`; Threads sends them on to `redirect`
    /// with `state` and a code.
    public func consent(state: String, redirect: String, scopes: [String]) -> String {
        Self.consent + "?"
            + Self.form([
                ("client_id", credential.id), ("redirect_uri", redirect), ("scope", scopes.joined(separator: ",")), ("response_type", "code"),
                ("state", state),
            ])
    }

    /// The short-lived token for `code`, which Threads handed to `redirect`. A trailing `#_`, which Threads may
    /// add to the code in the redirect, is not part of it.
    public func token(code: String, redirect: String) async throws(Error) -> Token {
        let code = code.hasSuffix("#_") ? String(code.dropLast(2)) : code
        let fields = [
            ("client_id", credential.id), ("client_secret", credential.secret), ("code", code), ("grant_type", "authorization_code"),
            ("redirect_uri", redirect),
        ]
        return try Self.token(try accepted(try await post(Self.host + "/oauth/access_token", fields)))
    }

    /// A long-lived token, good for 60 days, in place of the short-lived `token`.
    public func token(exchanging token: String) async throws(Error) -> Token {
        let query = Self.form([("grant_type", "th_exchange_token"), ("client_secret", credential.secret), ("access_token", token)])
        return try Self.token(try accepted(try await answer(.get, Self.host + "/access_token?" + query)))
    }

    /// A new long-lived token in place of `token`, which must be at least a day old and not expired.
    public func token(refreshing token: String) async throws(Error) -> Token {
        let query = Self.form([("grant_type", "th_refresh_token"), ("access_token", token)])
        return try Self.token(try accepted(try await answer(.get, Self.host + "/refresh_access_token?" + query)))
    }

    static func token(_ answer: Answer) throws(Error) -> Token {
        let members = try members(answer.bytes)
        guard let access = members["access_token"]?.string else { throw .unreadable("access_token") }
        return Token(access: access, lifetime: members["expires_in"]?.number?.int)
    }

    /// The signed-in person's Threads profile.
    public func me(access: String) async throws(Error) -> Facebook.Threads.Profile {
        let members = try Self.members(try accepted(try await get(Self.api + "/me?fields=id,username", access: access)).bytes)
        guard let id = members["id"]?.string else { throw .unreadable("id") }
        return Facebook.Threads.Profile(id: id, username: members["username"]?.string ?? id)
    }
}
