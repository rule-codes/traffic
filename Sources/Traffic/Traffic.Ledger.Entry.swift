public import Cardinal
public import Time

extension Traffic.Ledger {
    public struct Entry: Hashable, Sendable {
        public let at: Time.Instant

        public let kind: Traffic.Ledger.Kind

        public let channel: Traffic.Channel

        public let currency: String

        public let count: Cardinal

        public let cents: Int

        public init(
            at: Time.Instant,
            kind: Traffic.Ledger.Kind,
            channel: Traffic.Channel,
            currency: String = "",
            count: Cardinal,
            cents: Int = 0
        ) {
            self.at = at
            self.kind = kind
            self.channel = channel
            self.currency = currency
            self.count = count
            self.cents = cents
        }
    }
}
