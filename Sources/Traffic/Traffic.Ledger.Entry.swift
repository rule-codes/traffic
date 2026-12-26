public import Cardinal
public import Money
public import Time

extension Traffic.Ledger {
    public struct Entry: Hashable, Sendable {
        public let at: Time.Instant

        public let kind: Traffic.Ledger.Kind

        public let channel: Traffic.Channel

        public let count: Cardinal

        public let money: Money?

        public init(
            at: Time.Instant,
            kind: Traffic.Ledger.Kind,
            channel: Traffic.Channel,
            count: Cardinal,
            money: Money? = nil
        ) {
            self.at = at
            self.kind = kind
            self.channel = channel
            self.count = count
            self.money = money
        }
    }
}
