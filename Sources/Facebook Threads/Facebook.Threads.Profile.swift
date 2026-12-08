extension Facebook.Threads {
    /// A Threads profile: its id and its username.
    @frozen
    public struct Profile: Sendable, Hashable {
        public let id: String
        public let username: String

        public init(id: String, username: String) {
            self.id = id
            self.username = username
        }
    }
}
