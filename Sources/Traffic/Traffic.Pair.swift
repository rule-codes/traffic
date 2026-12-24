extension Traffic {
    public struct Pair: Hashable, Sendable {
        public let channel: String

        public let source: String

        public init(channel: String, source: String) {
            self.channel = channel
            self.source = source
        }
    }
}
