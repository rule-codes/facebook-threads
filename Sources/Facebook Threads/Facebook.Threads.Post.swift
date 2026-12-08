extension Facebook.Threads {
    /// A post on Threads: its id and its address, when Threads gave one.
    @frozen
    public struct Post: Sendable, Hashable {
        public let id: String
        public let permalink: String?

        public init(id: String, permalink: String? = nil) {
            self.id = id
            self.permalink = permalink
        }
    }
}
