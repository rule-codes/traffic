#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Testing
    import Traffic

    extension Allocations {
        enum Counted {
            struct Store: Traffic.Store {
                func pairs() throws(Never) -> [Traffic.Pair] { [] }

                func count(_ event: Traffic.Event) throws(Never) {}
            }
        }

        // CEILING: The count holds the queue itself, made and filled here because run(into:) empties it, and the set of known pairs.
        @Test(.timeLimit(.minutes(1)))
        func `Traffic.Queue.run(into:) writes what a queue holds`() async throws {
            let product = try #require(Traffic.Product("app"))
            let event = Traffic.Event(product: product, kind: .visit, channel: .untagged)
            await Self.record("Traffic.Queue.run(into:cap:refresh:clock:report:)", expected: 8) {
                let queue = {
                    let (intake, queue) = Traffic.queue(capacity: 4)
                    intake.add(event)
                    intake.add(event)
                    return queue
                }()
                await queue.run(into: Counted.Store(), clock: ContinuousClock()) { _ in }
            }
        }
    }
#endif
