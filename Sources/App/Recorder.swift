import AVFoundation
import Core

@MainActor
final class Recorder {
    enum Failure: Error { case couldNotStart, empty }
    private var active: AVAudioRecorder?
    var isRecording: Bool { active != nil }

    func start(in store: RecordingStore) throws -> AVAudioRecorder {
        let url = try store.newFile()
        let recorder = try AVAudioRecorder(url: url, settings: [
            AVFormatIDKey: kAudioFormatMPEG4AAC,
            AVSampleRateKey: 44_100,
            AVNumberOfChannelsKey: 1,
            AVEncoderBitRateKey: 96_000
        ])
        recorder.isMeteringEnabled = true
        guard recorder.record() else {
            recorder.deleteRecording()
            throw Failure.couldNotStart
        }
        active = recorder
        return recorder
    }

    func stop(discard: Bool = false) throws -> URL? {
        guard let recorder = active else { return nil }
        active = nil
        recorder.stop()
        if discard {
            recorder.deleteRecording()
            return nil
        }
        guard let audio = try? AVAudioFile(forReading: recorder.url), audio.length > 0 else {
            if (try? recorder.url.resourceValues(forKeys: [.fileSizeKey]).fileSize) == 0 {
                recorder.deleteRecording()
            }
            throw Failure.empty
        }
        return recorder.url
    }
}
