# facebook-threads

Use this package when a program posts a video on a Threads profile by itself. It builds the address where a person signs in with Threads, exchanges the code for a token, exchanges that for a long-lived token and refreshes it, reads the signed-in profile, and posts a video through a media container. Threads fetches the video from a link you give it, so no bytes pass through the program. It goes out on an `HTTP.Client` you give it and keeps nothing between calls.

## Laws

- Every call but the token endpoints goes to Threads API `Client.version` at `graph.threads.com`.
- `consent(state:redirect:scopes:)` asks for a code with the scopes joined by commas.
- `token(code:redirect:)` posts the code as a form, with the app's id and secret, after removing a trailing `#_` from it.
- `token(exchanging:)` and `token(refreshing:)` are GETs with the token in the query, as Threads documents them; a refresh takes a long-lived token that is at least a day old and not expired.
- Every other call sends its token in the Authorization header as `Bearer`, never in an address.
- `me(access:)` gives the profile's id as a string, as Threads wrote it.
- `container(video:text:on:access:)` makes a video container; `publish(_:on:access:)` posts it and gives the post's id; `post(_:access:)` gives its permalink.
- Statuses are Threads' own words, kept as strings.
- A read of one object (`container`, `post`) gives nil when Threads answers error code 100 with subcode 33, which says the object is unknown or cannot be read with this token.
- An answer outside 2xx is `Error.refused` with the status and Threads' code, subcode and message when it gave them.
