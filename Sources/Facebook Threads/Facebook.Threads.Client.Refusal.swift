extension Facebook.Threads.Client {
    /// An answer outside 2xx: its status, and Threads' error code, subcode and message when it gave them.
    // UNFROZEN: Threads' error answer has more fields (type, trace id) that a caller may come to need.
    public struct Refusal: Sendable, Hashable {
        public let status: Int
        public let code: Int?
        public let subcode: Int?
        public let message: String

        public init(status: Int, code: Int? = nil, subcode: Int? = nil, message: String = "") {
            self.status = status
            self.code = code
            self.subcode = subcode
            self.message = message
        }
    }
}

extension Facebook.Threads.Client.Refusal {
    /// Whether Threads said the object does not exist, or cannot be read with this token (code 100, subcode 33).
    public var unknown: Bool { code == 100 && subcode == 33 }
}
