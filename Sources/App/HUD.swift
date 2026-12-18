import SwiftUI
import AVFoundation

@MainActor @Observable
private final class Indicator {
    var message: String?
    var icon = ""
    var handsFree = false
    var duration = "0:00"
    var levels = Array(repeating: 0.0, count: 21)
}

private struct Badge: View {
    let state: Indicator

    var body: some View {
        HStack(spacing: 12) {
            if let message = state.message {
                Image(systemName: state.icon).foregroundStyle(.secondary)
                Text(message).font(.body.weight(.medium))
            } else {
                Circle().fill(.red).frame(width: 10, height: 10)
                HStack(spacing: 2) {
                    ForEach(state.levels.indices, id: \.self) { i in
                        Capsule().frame(width: 2.5, height: 3 + 21 * state.levels[i])
                    }
                }.frame(height: 24)
                if state.handsFree {
                    Image(systemName: "lock.fill").accessibilityLabel("Hands-free recording")
                }
                Text(state.duration).font(.body.monospacedDigit().weight(.medium))
            }
        }
        .padding(.horizontal, 20).frame(height: 48)
        .foregroundStyle(.white)
        .background(.black.opacity(0.8), in: Capsule())
        .background(.thinMaterial, in: Capsule())
        .overlay(Capsule().strokeBorder(.white.opacity(0.16)))
        .shadow(color: .black.opacity(0.2), radius: 8, y: 3)
        .padding(14)
        .fixedSize()
    }
}

@MainActor
final class HUD {
    private let state = Indicator()
    private let panel = NSPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel],
                                backing: .buffered, defer: false)
    private var timer: Timer?
    private var dismissal: Task<Void, Never>?

    init() {
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.ignoresMouseEvents = true
        panel.hidesOnDeactivate = false
        panel.level = .statusBar
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
        panel.contentView = NSHostingView(rootView: Badge(state: state))
    }

    func recording(_ recorder: AVAudioRecorder, handsFree: Bool) {
        reset()
        state.handsFree = handsFree
        state.message = nil
        state.duration = "0:00"
        state.levels = Array(repeating: 0, count: state.levels.count)
        show()
        let timer = Timer(timeInterval: 0.065, repeats: true) { [weak self, weak recorder] _ in
            MainActor.assumeIsolated {
                guard let self, let recorder else { return }
                recorder.updateMeters()
                let level = max(0, min(1, (Double(recorder.averagePower(forChannel: 0)) + 55) / 50))
                self.state.levels.removeFirst()
                self.state.levels.append(level)
                let seconds = Int(recorder.currentTime)
                self.state.duration = String(format: "%d:%02d", seconds / 60, seconds % 60)
            }
        }
        self.timer = timer
        RunLoop.main.add(timer, forMode: .common)
    }

    func notify(_ message: String, icon: String = "doc.on.clipboard") {
        reset()
        state.icon = icon
        state.message = message
        show()
        dismissal = Task {
            try? await Task.sleep(for: .seconds(2.5))
            if !Task.isCancelled { panel.orderOut(nil) }
        }
    }

    func hide() {
        reset()
        panel.orderOut(nil)
    }

    private func reset() {
        timer?.invalidate()
        dismissal?.cancel()
    }

    private func show() {
        guard let screen = NSScreen.screens.first(where: { $0.frame.contains(NSEvent.mouseLocation) })
                ?? NSScreen.main, let view = panel.contentView else { return }
        view.layoutSubtreeIfNeeded()
        let size = view.fittingSize
        panel.setFrame(NSRect(x: screen.visibleFrame.midX - size.width / 2,
                              y: screen.visibleFrame.minY + 22,
                              width: size.width, height: size.height), display: true)
        panel.orderFrontRegardless()
    }
}
