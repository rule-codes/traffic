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
    public var totals: [String: Int] {
        entries.reduce(into: [:]) { totals, entry in
            if !entry.currency.isEmpty {
                totals[entry.currency, default: 0] += entry.cents
            }
        }
    }
}
