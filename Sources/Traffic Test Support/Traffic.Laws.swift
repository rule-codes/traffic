public import Traffic

extension Traffic {
    public enum Laws {}
}

extension Traffic.Laws {
    public static func counts<Store: Traffic.Store>(
        _ store: Store,
        _ event: Traffic.Event
    ) async throws(Store.Failure) -> Bool {
        try await store.count(event)
        let pair = Traffic.Pair(channel: event.channel.slug, source: event.source.name)
        return try await store.pairs().contains(pair)
    }

    public static func distinct<Store: Traffic.Store>(
        _ store: Store,
        _ event: Traffic.Event
    ) async throws(Store.Failure) -> Bool {
        try await store.count(event)
        try await store.count(event)
        let pairs = try await store.pairs()
        return Set(pairs).count == pairs.count
    }

    public static func totals<Provider: Traffic.Provider>(_ provider: Provider) async throws(Provider.Failure) -> Bool {
        let ledger = try await provider.ledger()
        do {
            _ = try ledger.totals
            return true
        } catch {
            return false
        }
    }
}
