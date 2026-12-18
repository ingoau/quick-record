/// A tap or a normal keyboard shortcut should never produce an audio file.
public struct HoldGesture {
    public enum Action: Equatable {
        case arm, disarm, start, finish, cancel
    }
    private enum Phase { case idle, waiting, recording, blocked }
    private var phase: Phase = .idle

    public init() {}

    public mutating func update(held: Bool, interrupted: Bool = false) -> Action? {
        if !held {
            defer { phase = .idle }
            switch phase {
            case .waiting: return .disarm
            case .recording: return interrupted ? .cancel : .finish
            case .idle, .blocked: return nil
            }
        }
        if interrupted {
            defer { phase = .blocked }
            switch phase {
            case .waiting: return .disarm
            case .recording: return .cancel
            case .idle, .blocked: return nil
            }
        }
        guard phase == .idle else { return nil }
        phase = .waiting
        return .arm
    }

    public mutating func delayElapsed() -> Action? {
        guard phase == .waiting else { return nil }
        phase = .recording
        return .start
    }
}
