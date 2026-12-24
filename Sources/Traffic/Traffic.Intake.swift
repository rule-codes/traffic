import Async_Channel

extension Traffic {
    public final class Intake: Sendable {
        private let sender: Async.Channel<Traffic.Event, Never>.Sender

        init(_ sender: consuming Async.Channel<Traffic.Event, Never>.Sender) {
            self.sender = sender
        }
    }
}

extension Traffic.Intake {
    @discardableResult
    public func add(_ event: Traffic.Event) -> Bool {
        switch sender.offer(event) {
        case .sent: true
        case .refused: false
        }
    }
}
