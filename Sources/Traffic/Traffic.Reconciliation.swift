extension Traffic {
    public struct Reconciliation: Hashable, Sendable {
        public let note: String

        public init(note: String) {
            self.note = note
        }
    }
}

extension Traffic.Reconciliation {
    public var isReconciled: Bool { note.isEmpty }
}
