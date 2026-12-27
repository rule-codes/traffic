public import IETF_RFC_9110

extension Traffic {
    public struct Visitor: Sendable {
        public let isPerson: Bool
    }
}

extension Traffic.Visitor {
    public init(_ headers: IETF.RFC.`9110`.Message.Headers) {
        func text(_ name: IETF.RFC.`9110`.Field.Name) -> String {
            headers[name].first?.text.lowercased() ?? ""
        }
        let agent = text(.userAgent)
        let purpose =
            text(IETF.RFC.`9110`.Field.Name(unchecked: "Sec-Purpose")) + " "
            + text(IETF.RFC.`9110`.Field.Name(unchecked: "Purpose"))
        self.isPerson =
            !agent.isEmpty && !Self.machines.contains { Self.holds(agent, $0) }
            && !Self.holds(purpose, "prefetch") && !Self.holds(purpose, "prerender")
    }

    private static var machines: [String] {
        [
            "bot", "crawl", "spider", "slurp", "preview", "facebookexternalhit", "embedly", "cardyb", "bluesky",
            "whatsapp", "curl", "wget", "python", "go-http", "java/", "okhttp", "node-fetch", "axios", "headless",
            "lighthouse", "monitor", "uptime", "scrapy", "httpclient",
        ]
    }

    private static func holds(_ text: String, _ word: String) -> Bool {
        var start = text.utf8.startIndex
        while start != text.utf8.endIndex {
            if text.utf8[start...].starts(with: word.utf8) { return true }
            text.utf8.formIndex(after: &start)
        }
        return false
    }
}

extension Traffic.Visitor: Swift.Equatable {}
extension Traffic.Visitor: Swift.Hashable {}
