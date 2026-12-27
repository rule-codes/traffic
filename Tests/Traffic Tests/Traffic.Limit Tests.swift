import IETF_RFC_9110
import Testing
import Throttle
import Traffic

@Suite
struct `Traffic.Limit Tests` {

    private static func caller(_ address: String) -> Traffic.Caller {
        Traffic.Caller(IETF.RFC.`9110`.Message.Headers([]), peer: address)
    }

    @Test
    func `each caller gets a bounded number a minute, and again after it`() async throws {
        let limit = Traffic.Limit<ContinuousClock.Instant>(try Throttle(2, per: .seconds(60)))
        let start = ContinuousClock.now
        #expect(await limit.admits(Self.caller("a"), at: start))
        #expect(await limit.admits(Self.caller("a"), at: start))
        #expect(await limit.admits(Self.caller("a"), at: start) == false)
        #expect(await limit.admits(Self.caller("b"), at: start))
        #expect(await limit.admits(Self.caller("a"), at: start.advanced(by: .seconds(61))))
    }

    #if os(macOS) || os(Linux) || os(Windows)
        @Test
        func `two instants of a limit are as far apart as a duration can say, and no further`() async throws {
            let limit = Traffic.Limit<Moment>(try Throttle(1, per: .seconds(60)))
            #expect(await limit.admits(Self.caller("a"), at: Moment(.zero - Moment.last.offset)))
            #expect(await limit.admits(Self.caller("a"), at: Moment(.zero)))
            await #expect(processExitsWith: .failure) {
                let limit = Traffic.Limit<Moment>(try Throttle(1, per: .seconds(60)))
                _ = await limit.admits(Self.caller("a"), at: .first)
                _ = await limit.admits(Self.caller("a"), at: Moment(.zero))
            }
        }

        @Test
        func `a limit that refuses needs an instant at which it admits again`() async throws {
            let limit = Traffic.Limit<Moment>(try Throttle(1, per: .seconds(60)))
            let latest = Moment.last.advanced(by: .seconds(-60))
            #expect(await limit.admits(Self.caller("a"), at: latest))
            #expect(await !limit.admits(Self.caller("a"), at: latest))
            await #expect(processExitsWith: .failure) {
                let limit = Traffic.Limit<Moment>(try Throttle(1, per: .seconds(60)))
                _ = await limit.admits(Self.caller("a"), at: .last)
                _ = await limit.admits(Self.caller("a"), at: .last)
            }
        }
    #endif
}
