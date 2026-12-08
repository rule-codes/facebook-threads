public import HTTP
public import HTTP_Client

extension Facebook.Threads.Client {
    @frozen
    public enum Error: Swift.Error, Sendable, Equatable {
        case unreachable(HTTP.Client.Error)
        case refused(Refusal)
        case unreadable(String)
    }
}
