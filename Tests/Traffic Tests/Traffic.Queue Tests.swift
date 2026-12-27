import Cardinal
import Synchronization
import Testing
import Traffic

private enum Refused: Swift.Error {
    case refused
}

private actor Memory: Traffic.Store {
    var known: [Traffic.Pair]
    var counted: [Traffic.Event] = []
    var failing: Int
    var reads = 0

    init(known: [Traffic.Pair] = [], failing: Int = 0) {
        self.known = known
        self.failing = failing
    }

    func pairs() throws(Refused) -> [Traffic.Pair] {
        reads += 1
        return known
    }

    func count(_ event: Traffic.Event) throws(Refused) {
        if failing > 0 {
            failing -= 1
            throw .refused
        }
        counted.append(event)
    }
}

private final class Readings: Clock {
    let left: Mutex<[Moment]>

    init(_ readings: [Moment]) {
        self.left = Mutex(readings.reversed())
    }

    var now: Moment { left.withLock { $0.popLast() } ?? Moment(.zero) }

    var minimumResolution: Duration { .zero }

    func sleep(until deadline: Moment, tolerance: Duration?) {}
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

    @Test
    func `the known pairs are read once, and again only when they are older than the refresh`() async {
        let store = Memory()
        let events = [Self.event("x"), Self.event("y"), Self.event("z")]
        await Self.queue(of: events)
            .run(into: store, refresh: .seconds(10), clock: Readings([Moment(.zero), Moment(.seconds(10)), Moment(.seconds(11))])) { _ in }
        #expect(await store.reads == 2)
        #expect(await store.counted.count == 3)
    }

    @Test
    func `after a refused count, which is reported, the known pairs are read again`() async {
        let store = Memory(failing: 1)
        let reported = Mutex<[Refused]>([])
        await Self.queue(of: [Self.event("x"), Self.event("y"), Self.event("z")])
            .run(into: store, clock: Readings([])) { error in reported.withLock { $0.append(error) } }
        #expect(reported.withLock { $0 } == [.refused])
        #expect(await store.reads == 2)
    }

    #if os(macOS) || os(Linux) || os(Windows)
        @Test
        func `two readings of the clock are as far apart as a duration can say, and no further`() async {
            let store = Memory()
            await Self.queue(of: [Self.event("x"), Self.event("y")])
                .run(into: store, clock: Readings([Moment(.zero), .last])) { _ in }
            #expect(await store.reads == 2)
            await #expect(processExitsWith: .failure) {
                await Self.queue(of: [Self.event("x"), Self.event("y")])
                    .run(into: Memory(), clock: Readings([.first, Moment(.zero)])) { _ in }
            }
        }
    #endif
}
