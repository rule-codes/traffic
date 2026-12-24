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
}
