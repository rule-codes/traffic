import Async_Channel
public import Cardinal

extension Traffic {
    public struct Queue: Sendable {
        private let receiver: Async.Channel<Traffic.Event, Never>.Receiver.Shared

        init(_ receiver: Async.Channel<Traffic.Event, Never>.Receiver.Shared) {
            self.receiver = receiver
        }
    }

    public static func queue(capacity: Cardinal = 10_000) -> (Traffic.Intake, Traffic.Queue) {
        let ends = Async.Channel<Traffic.Event, Never>.ends(capacity: capacity)
        return (Traffic.Intake(ends.sender), Traffic.Queue(ends.receiver.share()))
    }
}

extension Traffic.Queue {
    public func run<Store: Traffic.Store, Timer: Clock>(
        into store: Store,
        cap: Cardinal = 100,
        refresh: Duration = .seconds(300),
        clock: Timer,
        report: @Sendable (Store.Failure) -> Void
    ) async where Timer.Duration == Duration {
        var pairs: Traffic.Pairs?
        var readAt: Timer.Instant?
        while true {
            let next: Traffic.Event?
            do throws(Async.Channel<Traffic.Event, Never>.Interruption) {
                next = try await receiver.next()
            } catch {
                return
            }
            guard let event = next else { return }
            do throws(Store.Failure) {
                let now = clock.now
                if pairs == nil || readAt.map({ $0.duration(to: now) > refresh }) != false {
                    pairs = Traffic.Pairs(cap: cap, known: try await store.pairs())
                    readAt = now
                }
                guard var admitting = pairs else { continue }
                let admitted = admitting.admit(event)
                pairs = admitting
                try await store.count(admitted)
            } catch {
                report(error)
                pairs = nil
            }
        }
    }
}
