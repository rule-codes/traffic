extension Traffic.Ledger {
    public enum Kind: String, Hashable, Sendable, CaseIterable {
        case checkout
        case abandoned
        case sale
        case refund
        case fee
    }
}
