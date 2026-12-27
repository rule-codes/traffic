public import ISO_4217
public import Money

extension Traffic {
    public struct Ledger: Sendable {
        public let entries: [Entry]

        public let note: String

        public init(entries: [Entry], note: String = "") {
            self.entries = entries
            self.note = note
        }
    }
}

extension Traffic.Ledger {
    public var totals: [ISO.`4217`.Code: Money] {
        get throws(Money.Error) {
            var totals: [ISO.`4217`.Code: Money] = [:]
            for money in entries.compactMap(\.money) {
                totals[money.currency] = try totals[money.currency]?.adding(money) ?? money
            }
            return totals
        }
    }
}

extension Traffic.Ledger: Swift.Equatable {}
extension Traffic.Ledger: Swift.Hashable {}
