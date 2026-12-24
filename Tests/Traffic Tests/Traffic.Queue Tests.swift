import Cardinal
import Testing
import Traffic

private enum Refused: Swift.Error {
    case refused
}

private actor Memory: Traffic.Store {
    var known: [Traffic.Pair]
    var counted: [Traffic.Event] = []
    var failing: Int

    init(known: [Traffic.Pair] = [], failing: Int = 0) {
        self.known = known
        self.failing = failing
    }

    func pairs() throws(Refused) -> [Traffic.Pair] { known }

    func count(_ event: Traffic.Event) throws(Refused) {
        if failing > 0 {
            failing -= 1
            throw .refused
        }
        counted.append(event)
    }
}

@Suite
struct `Traffic.Queue Tests` {

    private static func event(_ channel: String, host: String = "") -> Traffic.Event {
        Traffic.Event(
            product: Traffic.Product("app")!,
            kind: .visit,
            channel: Traffic.Channel(channel)!,
            source: host.isEmpty ? .none : Traffic.Source(referer: "https://\(host)/", site: "example.org")
        )
    }

    private static func queue(of events: [Traffic.Event]) -> Traffic.Queue {
        let (intake, queue) = Traffic.queue()
        for event in events {
            intake.add(event)
        }
        return queue
    }

    @Test
    func `a full queue drops the count and not the caller`() {
        let (intake, queue) = Traffic.queue(capacity: 1)
        #expect(intake.add(Self.event("x")))
        #expect(intake.add(Self.event("x")) == false)
        _ = queue
    }

    @Test
    func `a count the store refuses is dropped, and the next is written`() async {
        let store = Memory(failing: 1)
        await Self.queue(of: [Self.event("x"), Self.event("y")]).run(into: store, clock: ContinuousClock()) { _ in }
        #expect(await store.counted.map(\.channel.slug) == ["y"])
    }

    @Test
    func `a new pair past the cap counts as overflow, and an own channel loses its source`() async {
        let store = Memory(known: [Traffic.Pair(channel: "x", source: ""), Traffic.Pair(channel: "y", source: "")])
        let events = [
            Self.event("x"), Self.event("z"), Self.event("spam-1"), Self.event("spam-2", host: "spam.example"),
            Self.event("untagged", host: "spam.example"), Self.event("z"),
        ]
        await Self.queue(of: events).run(into: store, cap: 3, clock: ContinuousClock()) { _ in }
        let counted = await store.counted.map { [$0.channel.slug, $0.source.name] }
        #expect(counted == [["x", ""], ["z", ""], ["overflow", ""], ["overflow", ""], ["untagged", ""], ["z", ""]])
    }
}
