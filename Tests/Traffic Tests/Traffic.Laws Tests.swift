import Testing
import Traffic
import Traffic_Test_Support

private actor Held: Traffic.Store {
    let isDoubling: Bool
    var held: [Traffic.Pair] = []

    init(isDoubling: Bool = false) {
        self.isDoubling = isDoubling
    }

    func pairs() -> [Traffic.Pair] { held }

    func count(_ event: Traffic.Event) {
        let pair = Traffic.Pair(channel: event.channel.slug, source: event.source.name)
        if isDoubling || !held.contains(pair) {
            held.append(pair)
        }
    }
}

private struct Empty: Traffic.Provider {
    func ledger() -> Traffic.Ledger { Traffic.Ledger(entries: []) }
}

@Suite struct `Traffic.Laws Tests` {
    static func event() throws -> Traffic.Event {
        Traffic.Event(product: try #require(Traffic.Product("app")), kind: .visit, channel: .untagged)
    }

    @Test func `a store that holds each pair once keeps the laws of a store`() async throws {
        let event = try Self.event()
        #expect(await Traffic.Laws.counts(Held(), event))
        #expect(await Traffic.Laws.distinct(Held(), event))
    }

    @Test func `a store that holds a pair twice breaks them`() async throws {
        let event = try Self.event()
        #expect(await !Traffic.Laws.distinct(Held(isDoubling: true), event))
    }

    @Test func `a ledger with no entries has its totals`() async {
        #expect(await Traffic.Laws.totals(Empty()))
    }
}
