import IETF_RFC_9110
import Testing
import Traffic

@Suite
struct `Traffic.Visitor Tests` {

    private static func headers(_ pairs: [(String, String)]) -> IETF.RFC.`9110`.Message.Headers {
        IETF.RFC.`9110`.Message.Headers(
            pairs.map { IETF.RFC.`9110`.Field(name: .init(unchecked: $0.0), value: .init(unchecked: $0.1)) }
        )
    }

    private static let browser =
        "Mozilla/5.0 (Macintosh; Intel Mac OS X 15_0) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/26.0 Safari/605.1.15"

    @Test
    func `a browser is a person`() {
        #expect(Traffic.Visitor(Self.headers([("User-Agent", Self.browser)])).isPerson)
    }

    @Test(arguments: [
        "Twitterbot/1.0", "Mozilla/5.0 (compatible; Bluesky Cardyb/1.1; +mailto:support@bsky.app)",
        "facebookexternalhit/1.1", "Mozilla/5.0 (compatible; Googlebot/2.1)", "curl/8.7.1", "python-requests/2.32", "an agent named bot", "",
    ])
    func `a bot, a link preview or a tool is no person`(agent: String) {
        #expect(!Traffic.Visitor(Self.headers([("User-Agent", agent)])).isPerson)
    }

    @Test(arguments: [("Sec-Purpose", "prefetch"), ("Purpose", "Prefetch"), ("Sec-Purpose", "prerender")])
    func `a prefetch is no person's view`(name: String, value: String) {
        #expect(!Traffic.Visitor(Self.headers([("User-Agent", Self.browser), (name, value)])).isPerson)
    }

    @Test
    func `the caller is the last forwarded entry, else the peer`() {
        let forwarded = Self.headers([("X-Forwarded-For", "1.1.1.1, 9.9.9.9")])
        let other = Self.headers([("X-Forwarded-For", "8.8.8.8, 9.9.9.9")])
        #expect(Traffic.Caller(forwarded, peer: "10.0.0.1") == Traffic.Caller(other, peer: "10.0.0.2"))
        #expect(Traffic.Caller(Self.headers([]), peer: "10.0.0.1") != Traffic.Caller(Self.headers([]), peer: "10.0.0.2"))
    }
}
