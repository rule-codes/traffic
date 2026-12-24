extension Traffic {
    public struct Zone: Hashable, Sendable {
        public let name: String

        public init?(_ name: some StringProtocol) {
            let isName =
                (1...64).contains(name.utf8.count)
                && name.utf8.allSatisfy {
                    (0x41...0x5A).contains($0 & ~0x20) || (0x30...0x39).contains($0)
                        || [0x2F, 0x5F, 0x2B, 0x2D].contains($0)
                }
            guard isName else { return nil }
            self.name = String(name)
        }
    }
}
