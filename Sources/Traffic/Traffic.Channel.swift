extension Traffic {
    public struct Channel: Hashable, Sendable {
        public let slug: String

        public init?(_ slug: some StringProtocol) {
            guard Traffic.isSlug(slug) else { return nil }
            self.slug = String(slug)
        }

        private init(known slug: String) {
            self.slug = slug
        }
    }
}

extension Traffic.Channel {
    public static var untagged: Self { Self(known: "untagged") }

    public static var unknown: Self { Self(known: "unknown") }

    public static var update: Self { Self(known: "update") }

    public static var homebrew: Self { Self(known: "homebrew") }

    public static var app: Self { Self(known: "app") }

    public static var stripe: Self { Self(known: "stripe") }

    public static var overflow: Self { Self(known: "overflow") }

    public var isOwn: Bool {
        [Self.untagged, .unknown, .update, .homebrew].contains(self)
    }

    public init?(query: some StringProtocol) {
        for field in query.split(separator: "&") {
            guard field.hasPrefix("ref="), field.utf8.count > 4 else { continue }
            let value = field.dropFirst(4)
            if value.utf8.elementsEqual("direct".utf8) {
                self = .untagged
            } else {
                self.init(value)
            }
            return
        }
        return nil
    }
}
