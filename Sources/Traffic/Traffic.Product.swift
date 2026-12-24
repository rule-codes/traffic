extension Traffic {
    public struct Product: Hashable, Sendable {
        public let slug: String

        public init?(_ slug: some StringProtocol) {
            guard Traffic.isSlug(slug) else { return nil }
            self.slug = String(slug)
        }
    }
}
