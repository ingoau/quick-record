import Testing
import Core

@Test func holdAndRelease() {
    var gesture = HoldGesture()
    #expect(gesture.update(held: true, at: 0) == .arm)
    #expect(gesture.update(held: true, at: 0.1) == nil)
    #expect(gesture.delayElapsed() == .start)
    #expect(gesture.delayElapsed() == nil)
    #expect(gesture.update(held: false, at: 3) == .finish)
    #expect(gesture.update(held: false, at: 3.1) == nil)
}

@Test func tapAndLateSecondPressAreIndependent() {
    var gesture = HoldGesture()
    #expect(gesture.update(held: true, at: 0) == .arm)
    #expect(gesture.update(held: false, at: 0.1) == .disarm)
    #expect(gesture.delayElapsed() == nil)
    #expect(gesture.update(held: true, at: 0.5) == .arm)
    #expect(gesture.delayElapsed() == .start)
}

@Test func chordsBreakDoubleTaps() {
    var gesture = HoldGesture()
    _ = gesture.update(held: true, at: 0)
    #expect(gesture.update(held: true, at: 0.05, interrupted: true) == .disarm)
    #expect(gesture.update(held: true, at: 0.06) == nil)
    #expect(gesture.update(held: false, at: 0.1) == nil)
    #expect(gesture.update(held: true, at: 0.2) == .arm)
    #expect(gesture.update(held: false, at: 0.3) == .disarm)
    #expect(gesture.update(held: false, at: 0.4, interrupted: true) == nil)
    #expect(gesture.update(held: true, at: 0.5) == .arm)
}

@Test func doublePressSurvivesReleaseAndTypingUntilNextPress() {
    var gesture = HoldGesture()
    #expect(gesture.update(held: true, at: 1) == .arm)
    #expect(gesture.update(held: false, at: 1.1) == .disarm)
    #expect(gesture.update(held: true, at: 1.25) == .startHandsFree)
    #expect(gesture.delayElapsed() == nil)
    #expect(gesture.update(held: true, at: 1.3) == nil)
    #expect(gesture.update(held: false, at: 1.4) == nil)
    #expect(gesture.update(held: false, at: 3, interrupted: true) == nil)
    #expect(gesture.update(held: true, at: 100) == .finish)
    #expect(gesture.update(held: true, at: 100.01) == nil)
    #expect(gesture.update(held: false, at: 100.1) == nil)
    #expect(gesture.update(held: true, at: 100.2) == .arm)
}

@Test func cancelHandsFreeResetsGesture() {
    var gesture = HoldGesture()
    _ = gesture.update(held: true, at: 0)
    _ = gesture.update(held: false, at: 0.1)
    _ = gesture.update(held: true, at: 0.2)
    _ = gesture.update(held: false, at: 0.3)
    #expect(gesture.cancel() == .cancel)
    #expect(gesture.update(held: true, at: 0.4) == .arm)
}

@Test func cancelWaitsForRelease() {
    var gesture = HoldGesture()
    _ = gesture.update(held: true, at: 0)
    _ = gesture.delayElapsed()
    #expect(gesture.update(held: true, at: 1, interrupted: true) == .cancel)
    #expect(gesture.update(held: true, at: 1.05) == nil)
    #expect(gesture.update(held: false, at: 1.1) == nil)
    #expect(gesture.update(held: true, at: 1.2) == .arm)
}
