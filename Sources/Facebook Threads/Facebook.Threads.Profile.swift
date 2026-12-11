extension Facebook.Threads {
    /// A Threads profile: its id and its username.
    // UNFROZEN: a record of the fields Threads reports for a profile, which grows as callers read more of them.
    public struct Profile: Sendable, Hashable {
        public let id: String
        public let username: String

        public init(id: String, username: String) {
            self.id = id
            self.username = username
        }
    }
}
