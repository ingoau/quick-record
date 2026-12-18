/// Use event timestamps for double taps, independent of main-thread scheduling.
public struct HoldGesture {
    public enum Action: Equatable {
        case arm, disarm, start, startHandsFree, finish, cancel
    }

    private enum Phase {
        case idle, waiting, tapped(at: Double), recording, latching, handsFree, blocked
    }

    private var phase = Phase.idle
    public init() {}

    public mutating func update(held: Bool, at time: Double, interrupted: Bool = false) -> Action? {
        switch phase {
        case .latching:
            // The second tap's own release must not stop the recording.
            if !held { phase = .handsFree }
        case .handsFree:
            guard held, !interrupted else { return nil }
            phase = .blocked
            return .finish
        case .blocked:
            if !held { phase = .idle }
        case .waiting:
            if interrupted { return cancel(held: held) }
            if !held {
                phase = .tapped(at: time)
                return .disarm
            }
        case .recording:
            if interrupted { return cancel(held: held) }
            if !held {
                phase = .idle
                return .finish
            }
        case .idle, .tapped:
            if interrupted { return cancel(held: held) }
            guard held else { return nil }
            if case .tapped(let last) = phase, (0...0.35).contains(time - last) {
                phase = .latching
                return .startHandsFree
            }
            phase = .waiting
            return .arm
        }
        return nil
    }

    public mutating func cancel(held: Bool = false) -> Action? {
        defer { phase = held ? .blocked : .idle }
        switch phase {
        case .waiting: return .disarm
        case .recording, .latching, .handsFree: return .cancel
        case .idle, .tapped, .blocked: return nil
        }
    }

    public mutating func delayElapsed() -> Action? {
        guard case .waiting = phase else { return nil }
        phase = .recording
        return .start
    }
}
