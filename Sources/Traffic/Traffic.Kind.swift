extension Traffic {
    public enum Kind: String, Hashable, Sendable, CaseIterable {
        case visit
        case download
        case updateCheck = "update_check"
        case checkout
        case abandoned
        case sale
        case refund
        case fee
        case activation
    }
}
