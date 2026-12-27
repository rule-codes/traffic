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
        do throws(Async.Channel<Traffic.Event, Never>.Interruption) {
            while let event = try await receiver.next() {
                do throws(Store.Failure) {
                    let now = clock.now
                    var admitting: Traffic.Pairs
                    if let pairs, let readAt, readAt.duration(to: now) <= refresh {
                        admitting = pairs
                    } else {
                        admitting = Traffic.Pairs(cap: cap, known: try await store.pairs())
                        readAt = now
                    }
                    let admitted = admitting.admit(event)
                    pairs = admitting
                    try await store.count(admitted)
                } catch {
                    report(error)
                    pairs = nil
                }
            }
        } catch {
            return
        }
    }
}
