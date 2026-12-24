extension Traffic {
    public protocol Provider: Sendable {
        associatedtype Failure: Swift.Error

        func ledger() async throws(Failure) -> Traffic.Ledger
    }
}
