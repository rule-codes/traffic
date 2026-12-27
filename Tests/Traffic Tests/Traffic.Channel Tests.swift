import Testing
import Traffic

@Suite
struct `Traffic.Channel Tests` {

    @Test(arguments: [
        ("ref=swift-forums", "swift-forums"), ("a=1&ref=x", "x"), ("ref=direct", "untagged"), ("ref=test-flow", "test-flow"),
        ("ref=&ref=x", "x"),
    ])
    func `a query names its channel by ref`(query: String, slug: String) {
        #expect(Traffic.Channel(query: query)?.slug == slug)
    }

    @Test(arguments: ["", "x=1", "ref=", "ref=Not+A+Slug%3Cscript%3E", "ref=a%22%3E%3Cscript%3E"])
    func `a query without a slug names no channel`(query: String) {
        #expect(Traffic.Channel(query: query) == nil)
    }

    @Test(arguments: [("x", "x"), ("direct", "untagged"), ("a&ref=b", nil), ("", nil)] as [(String, String?)])
    func `a reference that a checkout carries names its channel`(reference: String, slug: String?) {
        #expect(Traffic.Channel(reference: reference)?.slug == slug)
    }

    @Test(arguments: [
        (Traffic.Channel.untagged, "untagged", true), (.unknown, "unknown", true), (.update, "update", true),
        (.homebrew, "homebrew", true), (.app, "app", false), (.stripe, "stripe", false), (.test, "test", false),
        (.overflow, "overflow", false),
    ])
    func `a named channel has its slug, and four of them are the site's own`(
        channel: Traffic.Channel,
        slug: String,
        isOwn: Bool
    ) {
        #expect(channel.slug == slug)
        #expect(channel.isOwn == isOwn)
    }

    @Test(arguments: [
        ("https://news.ycombinator.com/item?id=1", "news.ycombinator.com"),
        ("https://www.reddit.com/r/swift/", "reddit.com"),
        ("https://example.org/page/?ref=x", ""),
        ("https://my-site.example/", "my-site.example"),
        ("https://my_site.example/", ""),
        ("http://192.0.2.1/page", "192.0.2.1"),
        ("http://[", ""),
        ("not a url", ""),
    ])
    func `a referer gives the linking host, the own site and anything else none`(referer: String, host: String) {
        #expect(Traffic.Source(referer: referer, site: "example.org").name == host)
    }

    @Test
    func `no referer is no source`() {
        #expect(Traffic.Source(referer: nil, site: "example.org") == .none)
    }

    @Test(arguments: [("app", true), ("my-app-2", true), ("", false), ("App", false), ("a b", false)])
    func `a product is named by a slug`(name: String, isSlug: Bool) {
        #expect(Traffic.Product(name)?.slug == (isSlug ? name : nil))
    }

    @Test(arguments: [("Europe/Amsterdam", true), ("Etc/GMT+1", true), ("", false), ("Europe/'Amsterdam", false)])
    func `a zone is named by the characters of a zone's name`(name: String, isZone: Bool) {
        #expect(Traffic.Zone(name)?.name == (isZone ? name : nil))
    }
}
