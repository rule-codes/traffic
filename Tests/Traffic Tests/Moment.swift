struct Moment: InstantProtocol {
    var offset: Duration

    init(_ offset: Duration) { self.offset = offset }

    func advanced(by duration: Duration) -> Moment { Moment(offset + duration) }

    func duration(to other: Moment) -> Duration {
        Duration(attoseconds: other.offset.attoseconds - offset.attoseconds)
    }

    static func < (first: Moment, second: Moment) -> Bool { first.offset < second.offset }
}

extension Moment {
    static var first: Moment { Moment(Duration(attoseconds: .min)) }

    static var last: Moment { Moment(Duration(attoseconds: .max)) }
}
