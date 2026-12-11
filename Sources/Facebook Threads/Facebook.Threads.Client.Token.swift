extension Facebook.Threads.Client {
    /// An access token, and the seconds it lasts when Threads said.
    // UNFROZEN: Threads' token answer has more fields (user id, token type) that a caller may come to need.
    public struct Token: Sendable, Hashable {
        public let access: String
        public let lifetime: Int?

        public init(access: String, lifetime: Int? = nil) {
            self.access = access
            self.lifetime = lifetime
        }
    }
}
