extension Facebook.Threads.Client {
    /// An access token, and the seconds it lasts when Threads said.
    @frozen
    public struct Token: Sendable, Hashable {
        public let access: String
        public let lifetime: Int?

        public init(access: String, lifetime: Int? = nil) {
            self.access = access
            self.lifetime = lifetime
        }
    }
}
