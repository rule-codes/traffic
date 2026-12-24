public import IETF_RFC_9110

extension Traffic {
    public struct Caller: Hashable, Sendable {
        let address: String
    }
}

extension Traffic.Caller {
    public init(_ headers: IETF.RFC.`9110`.Message.Headers, peer: String) {
        let forwarded = headers[IETF.RFC.`9110`.Field.Name(unchecked: "X-Forwarded-For")].last?.text
        let last = forwarded?.split(separator: ",", omittingEmptySubsequences: false).last
        let entry = String((last ?? "").filter { !$0.isWhitespace })
        self.address = entry.isEmpty ? peer : entry
    }
}
