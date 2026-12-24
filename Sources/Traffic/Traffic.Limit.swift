public import Throttle

extension Traffic {
    public actor Limit<Instant: InstantProtocol> where Instant.Duration == Duration {
        private var table: Throttle.Table<Traffic.Caller, Instant>

        public init(_ throttle: Throttle) {
            self.table = Throttle.Table([throttle])
        }
    }
}

extension Traffic.Limit {
    public func admits(_ caller: Traffic.Caller, at instant: Instant) -> Bool {
        table.attempt(for: caller, at: instant).admitted
    }
}
