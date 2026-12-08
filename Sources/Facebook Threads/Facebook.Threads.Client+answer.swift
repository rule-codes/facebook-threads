import Byte
import HTTP
import HTTP_Client
import IETF_RFC_3986
import IETF_RFC_8259
import IETF_RFC_9110

extension Facebook.Threads.Client {
    struct Answer {
        let status: Int
        let bytes: [UInt8]
    }

    func answer(
        _ method: IETF.RFC.`9110`.Method,
        _ address: String,
        authorization: String? = nil,
        headers extra: [(String, String)] = [],
        content: [Byte]? = nil
    ) async throws(Error) -> Answer {
        var fields = [("Accept", "application/json")] + extra
        if let authorization { fields.append(("Authorization", authorization)) }
        let request = IETF.RFC.`9110`.Message.Request(
            method: method,
            target: .resource(IETF.RFC.`3986`.URI(unchecked: address)),
            headers: .init(fields.map { IETF.RFC.`9110`.Field(name: .init(unchecked: $0.0), value: .init(unchecked: $0.1)) }),
            content: content
        )
        let response: IETF.RFC.`9110`.Message.Response<[Byte]>
        do throws(HTTP.Client.Error) {
            response = try await client.send(request)
        } catch {
            throw .unreachable(error)
        }
        return Answer(status: Int(response.status.code), bytes: (response.content ?? []).map(\.bitPattern))
    }

    /// A GET with the token in the Authorization header, so it never stands in an address.
    func get(_ address: String, access: String) async throws(Error) -> Answer {
        try await answer(.get, address, authorization: "Bearer " + access)
    }

    /// A POST of `fields` as a form, with the token in the Authorization header when there is one.
    func post(_ address: String, _ fields: [(String, String)], access: String? = nil) async throws(Error) -> Answer {
        try await answer(
            .post,
            address,
            authorization: access.map { "Bearer " + $0 },
            headers: [("Content-Type", "application/x-www-form-urlencoded")],
            content: Self.form(fields).utf8.map { Byte($0) }
        )
    }

    func accepted(_ answer: Answer) throws(Error) -> Answer {
        guard (200..<300).contains(answer.status) else { throw .refused(Self.refusal(answer)) }
        return answer
    }

    /// The members of the object Threads answered with, or nil when Threads said the object is unknown.
    func found(_ answer: Answer) throws(Error) -> IETF.RFC.`8259`.Object? {
        guard (200..<300).contains(answer.status) else {
            let refusal = Self.refusal(answer)
            if refusal.unknown { return nil }
            throw .refused(refusal)
        }
        return try Self.members(answer.bytes)
    }

    static func members(_ bytes: [UInt8], _ name: String = "") throws(Error) -> IETF.RFC.`8259`.Object {
        guard let value = try? IETF.RFC.`8259`.Decode.parse(bytes.map(Byte.init(bitPattern:))), let object = value.object else {
            throw .unreadable(name)
        }
        return object
    }

    static func refusal(_ answer: Answer) -> Refusal {
        guard let object = try? members(answer.bytes), let error = object["error"] else { return Refusal(status: answer.status) }
        return Refusal(
            status: answer.status,
            code: error["code"]?.number?.int,
            subcode: error["error_subcode"]?.number?.int,
            message: error["message"]?.string ?? ""
        )
    }

    static func escaped(_ text: String) -> String {
        let digits = Array("0123456789ABCDEF".utf8)
        var result: [UInt8] = []
        for byte in text.utf8 {
            switch byte {
            case UInt8(ascii: "a")...UInt8(ascii: "z"), UInt8(ascii: "A")...UInt8(ascii: "Z"), UInt8(ascii: "0")...UInt8(ascii: "9"),
                UInt8(ascii: "-"), UInt8(ascii: "."), UInt8(ascii: "_"), UInt8(ascii: "~"):
                result.append(byte)
            default:
                result.append(UInt8(ascii: "%"))
                result.append(digits[Int(byte >> 4)])
                result.append(digits[Int(byte & 15)])
            }
        }
        return String(decoding: result, as: UTF8.self)
    }

    static func form(_ fields: [(String, String)]) -> String {
        fields.map { escaped($0.0) + "=" + escaped($0.1) }.joined(separator: "&")
    }

    /// `/{id}` under the API, the id escaped.
    static func node(_ id: String) -> String {
        api + "/" + escaped(id)
    }
}
