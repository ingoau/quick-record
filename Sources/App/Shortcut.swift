import AppKit
import Core
import IOKit.hidsystem

enum Shortcut: String, CaseIterable {
    case rightOption = "Right Option"
    case leftOption = "Left Option"
    case function = "Fn / Globe"
    case rightControl = "Right Control"
    case rightCommand = "Right Command"

    private var mask: Int32 {
        switch self {
        case .rightOption: NX_DEVICERALTKEYMASK
        case .leftOption: NX_DEVICELALTKEYMASK
        case .function: NX_SECONDARYFNMASK
        case .rightControl: NX_DEVICERCTLKEYMASK
        case .rightCommand: NX_DEVICERCMDKEYMASK
        }
    }

    func isHeld(_ flags: NSEvent.ModifierFlags) -> Bool {
        flags.rawValue & UInt(mask) != 0
    }

    func isAlone(_ flags: NSEvent.ModifierFlags) -> Bool {
        let modifiers: NSEvent.ModifierFlags = [.command, .control, .option, .shift, .function]
        switch self {
        case .rightOption, .leftOption: return flags.intersection(modifiers) == .option
        case .function: return flags.intersection(modifiers) == .function
        case .rightControl: return flags.intersection(modifiers) == .control
        case .rightCommand: return flags.intersection(modifiers) == .command
        }
    }
}

@MainActor
final class ShortcutMonitor {
    var onAction: ((HoldGesture.Action) -> Void)?
    var shortcut: Shortcut = .rightOption {
        willSet { if newValue != shortcut { cancel() } }
    }
    private var global: Any?
    private var local: Any?
    private var hold = HoldGesture()
    private var delay: Task<Void, Never>?
    private var watchdog: Timer?

    func start() {
        if let global { NSEvent.removeMonitor(global) }
        if let local { NSEvent.removeMonitor(local) }
        let mask: NSEvent.EventTypeMask = [.flagsChanged, .keyDown]
        global = NSEvent.addGlobalMonitorForEvents(matching: mask) { [weak self] event in
            self?.handle(event)
        }
        local = NSEvent.addLocalMonitorForEvents(matching: mask) { [weak self] event in
            self?.handle(event)
            return event
        }
    }

    private func handle(_ event: NSEvent) {
        let flags = event.modifierFlags
        let held = shortcut.isHeld(flags)
        if event.type == .keyDown && event.keyCode == 53 {
            act(hold.cancel(held: held))
            return
        }
        let interrupted = event.type == .keyDown || (held && !shortcut.isAlone(flags))
        act(hold.update(held: held, at: event.timestamp, interrupted: interrupted))
    }

    func cancel() {
        act(hold.cancel())
    }

    private func act(_ action: HoldGesture.Action?) {
        guard let action else { return }
        switch action {
        case .arm:
            delay = Task { [weak self] in
                try? await Task.sleep(for: .milliseconds(230))
                guard !Task.isCancelled, let self else { return }
                // Check the physical modifier again in case a menu swallowed key-up.
                let flags = NSEvent.modifierFlags
                guard shortcut.isAlone(flags) else {
                    cancel()
                    return
                }
                act(hold.delayElapsed())
            }
        case .start:
            let timer = Timer(timeInterval: 0.15, repeats: true) { [weak self] _ in
                MainActor.assumeIsolated {
                    guard let self, !self.shortcut.isAlone(NSEvent.modifierFlags) else { return }
                    self.act(self.hold.update(held: false, at: ProcessInfo.processInfo.systemUptime))
                }
            }
            watchdog = timer
            RunLoop.main.add(timer, forMode: .common)
            onAction?(action)
        case .startHandsFree, .disarm, .cancel, .finish:
            delay?.cancel()
            watchdog?.invalidate()
            onAction?(action)
        }
    }
}
