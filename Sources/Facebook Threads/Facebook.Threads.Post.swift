extension Facebook.Threads {
    /// A post on Threads: its id and its address, when Threads gave one.
    // UNFROZEN: a record of the fields Threads reports for a post, which grows as callers read more of them.
    public struct Post: Sendable, Hashable {
        public let id: String
        public let permalink: String?

        public init(id: String, permalink: String? = nil) {
            self.id = id
            self.permalink = permalink
        }
    }
}
