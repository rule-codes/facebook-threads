import IETF_RFC_8259


extension Facebook.Threads.Client {
    /// A container for a video post on the profile `profile`, whose video Threads fetches from `link` itself, with
    /// `text`. Gives the container's id; nothing is posted yet.
    public func container(video link: String, text: String, on profile: String, access: String) async throws(Error) -> String {
        let answer = try accepted(
            try await post(Self.node(profile) + "/threads", [("media_type", "VIDEO"), ("video_url", link), ("text", text)], access: access)
        )
        guard let id = try Self.members(answer.bytes)["id"]?.string else { throw .unreadable("id") }
        return id
    }

    /// The container `id` with its status; nil when Threads does not know it.
    public func container(_ id: String, access: String) async throws(Error) -> Facebook.Threads.Container? {
        guard let members = try found(try await get(Self.node(id) + "?fields=id,status,error_message", access: access)) else { return nil }
        guard let id = members["id"]?.string else { throw .unreadable("id") }
        return Facebook.Threads.Container(id: id, status: members["status"]?.string ?? "", reason: members["error_message"]?.string)
    }

    /// Posts the container `container` on the profile `profile` and gives the post's id.
    public func publish(_ container: String, on profile: String, access: String) async throws(Error) -> String {
        let answer = try accepted(try await post(Self.node(profile) + "/threads_publish", [("creation_id", container)], access: access))
        guard let id = try Self.members(answer.bytes)["id"]?.string else { throw .unreadable("id") }
        return id
    }

    /// The post `id` with its address; nil when Threads does not know it.
    public func post(_ id: String, access: String) async throws(Error) -> Facebook.Threads.Post? {
        guard let members = try found(try await get(Self.node(id) + "?fields=id,permalink", access: access)) else { return nil }
        guard let id = members["id"]?.string else { throw .unreadable("id") }
        return Facebook.Threads.Post(id: id, permalink: members["permalink"]?.string)
    }
}
