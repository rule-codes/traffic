extension Traffic {
    public protocol Store: Sendable {
        associatedtype Failure: Swift.Error

        func pairs() async throws(Failure) -> [Traffic.Pair]

        func count(_ event: Traffic.Event) async throws(Failure)
    }
}
