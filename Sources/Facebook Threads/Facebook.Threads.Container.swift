extension Facebook.Threads {
    /// A media container as Threads reports it. `status` is Threads' own word (`IN_PROGRESS`, `FINISHED`,
    /// `PUBLISHED`, `ERROR`, `EXPIRED`), kept as given, and `reason` its error message when it gave one.
    // UNFROZEN: a record of the fields Threads reports for a container, which grows as callers read more of them.
    public struct Container: Sendable, Hashable {
        public let id: String
        public let status: String
        public let reason: String?

        public init(id: String, status: String, reason: String? = nil) {
            self.id = id
            self.status = status
            self.reason = reason
        }
    }
}
