import Testing
import Core

@Test func holdAndRelease() {
    var gesture = HoldGesture()
    #expect(gesture.update(held: true) == .arm)
    #expect(gesture.update(held: true) == nil)
    #expect(gesture.delayElapsed() == .start)
    #expect(gesture.delayElapsed() == nil)
    #expect(gesture.update(held: false) == .finish)
    #expect(gesture.update(held: false) == nil)
}

@Test func tapOrChordNeverStarts() {
    var gesture = HoldGesture()
    #expect(gesture.update(held: true) == .arm)
    #expect(gesture.update(held: false) == .disarm)
    #expect(gesture.delayElapsed() == nil)
    #expect(gesture.update(held: true) == .arm)
    #expect(gesture.update(held: true, interrupted: true) == .disarm)
    #expect(gesture.update(held: true) == nil)
    #expect(gesture.delayElapsed() == nil)
    #expect(gesture.update(held: false) == nil)
    #expect(gesture.update(held: true) == .arm)
}

@Test func cancelWaitsForRelease() {
    var gesture = HoldGesture()
    _ = gesture.update(held: true)
    _ = gesture.delayElapsed()
    #expect(gesture.update(held: true, interrupted: true) == .cancel)
    #expect(gesture.update(held: true) == nil)
    #expect(gesture.update(held: false) == nil)
    #expect(gesture.update(held: true) == .arm)
}
