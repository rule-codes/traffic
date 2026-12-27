public import Cardinal

extension Traffic {
    public struct Pairs: Sendable {
        public let cap: Cardinal

        var known: Set<Traffic.Pair>

        public init(cap: Cardinal, known: some Swift.Sequence<Traffic.Pair>) {
            self.cap = cap
            self.known = Set(known)
        }
    }
}

extension Traffic.Pairs {
    public mutating func admit(_ event: Traffic.Event) -> Traffic.Event {
        let pair = Traffic.Pair(channel: event.channel.slug, source: event.source.name)
        if known.contains(pair) {
            return event
        }
        if Cardinal(UInt(known.count)) < cap {
            known.insert(pair)
            return event
        }
        return Traffic.Event(
            product: event.product,
            kind: event.kind,
            channel: event.channel.isOwn ? event.channel : .overflow
        )
    }
}

extension Traffic.Pairs: Swift.Equatable {}
extension Traffic.Pairs: Swift.Hashable {}
