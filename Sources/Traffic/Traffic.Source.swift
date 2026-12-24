import IETF_RFC_3986
import IETF_RFC_791

extension Traffic {
    public struct Source: Hashable, Sendable {
        public let name: String

        private init(known name: String) {
            self.name = name
        }
    }
}

extension Traffic.Source {
    public static var none: Self { Self(known: "") }

    public init(referer: String?, site: String) {
        guard let referer, let linking = Self.uri(referer)?.host,
            let linked = linking.registeredNameValue ?? linking.ipv4Address?.description
        else {
            self = .none
            return
        }
        let name = linked.hasPrefix("www.") ? String(linked.dropFirst(4)) : linked
        let isName =
            (1...100).contains(name.utf8.count)
            && name.utf8.allSatisfy {
                (0x61...0x7A).contains($0) || (0x30...0x39).contains($0) || $0 == 0x2D || $0 == 0x2E
            }
        self = isName && name != site ? Self(known: name) : .none
    }

    private static func uri(_ text: String) -> IETF.RFC.`3986`.URI? {
        do throws(IETF.RFC.`3986`.Error) {
            return try IETF.RFC.`3986`.URI(text)
        } catch {
            return nil
        }
    }
}
