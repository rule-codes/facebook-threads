extension Facebook.Threads.Client {
    /// A Threads app's id and secret. A Meta app with the Threads use case has a Threads app id and secret of its own.
    @frozen
    public struct Credential: Sendable, Hashable {
        public let id: String
        public let secret: String

        public init(id: String, secret: String) {
            self.id = id
            self.secret = secret
        }
    }
}
