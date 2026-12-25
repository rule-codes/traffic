public import ISO_4217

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
    public var totals: [ISO.`4217`.Code: Int] {
        entries.reduce(into: [:]) { totals, entry in
            if let currency = entry.currency {
                totals[currency, default: 0] += entry.cents
            }
        }
    }
}
