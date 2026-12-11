public import HTTP
public import HTTP_Client

extension Facebook.Threads.Client {
    // UNFROZEN: a list of kinds of failure that gains a case when a new failure is told apart.
    public enum Error: Swift.Error, Sendable, Equatable {
        case unreachable(HTTP.Client.Error)
        case refused(Refusal)
        case unreadable(String)
    }
}
