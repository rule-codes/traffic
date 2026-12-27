public import Cardinal
public import Money
import Product_Macro
public import Time

extension Traffic.Ledger {
    @Memberwise
    public struct Entry: Hashable, Sendable {
        public let at: Time.Instant

        public let kind: Traffic.Ledger.Kind

        public let channel: Traffic.Channel

        public let count: Cardinal

        @Default(nil) public let money: Money?
    }
}
