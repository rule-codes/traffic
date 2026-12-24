extension Traffic {
    public struct Event: Hashable, Sendable {
        public let product: Traffic.Product

        public let kind: Traffic.Kind

        public let channel: Traffic.Channel

        public let source: Traffic.Source

        public init(
            product: Traffic.Product,
            kind: Traffic.Kind,
            channel: Traffic.Channel,
            source: Traffic.Source = .none
        ) {
            self.product = product
            self.kind = kind
            self.channel = channel
            self.source = source
        }
    }
}
