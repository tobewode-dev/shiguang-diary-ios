import Foundation
import AVFoundation
import SwiftUI

@MainActor
final class AudioRecorderManager: NSObject, ObservableObject, AVAudioRecorderDelegate, AVAudioPlayerDelegate {
    @Published var isRecording = false
    @Published var isPlaying = false
    @Published var currentlyPlayingFile: String?
    @Published var recordingDuration: TimeInterval = 0
    @Published var playbackProgress: Double = 0
    @Published var playbackCurrentTime: TimeInterval = 0
    @Published var playbackDuration: TimeInterval = 0
    @Published var audioLevels: [CGFloat] = Array(repeating: 0.15, count: 24)
    @Published var errorMessage: String?

    private var recorder: AVAudioRecorder?
    private var player: AVAudioPlayer?
    private var meterTimer: Timer?
    private var playbackTimer: Timer?
    private var currentRecordingFilename: String?

    func startRecording(directory: URL) {
        AVAudioApplication.requestRecordPermission { [weak self] granted in
            Task { @MainActor in
                guard let self = self else { return }
                if !granted {
                    self.errorMessage = "请在系统设置中允许访问麦克风以录制语音备忘录"
                    return
                }
                self.beginRecording(directory: directory)
            }
        }
    }

    private func beginRecording(directory: URL) {
        stopPlayback()
        errorMessage = nil

        let session = AVAudioSession.sharedInstance()
        do {
            try session.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker])
            try session.setActive(true)
        } catch {
            errorMessage = "无法初始化音频会话"
            return
        }

        let filename = "memo_\(UUID().uuidString).m4a"
        let url = directory.appendingPathComponent(filename)
        let settings: [String: Any] = [
            AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
            AVSampleRateKey: 44100.0,
            AVNumberOfChannelsKey: 1,
            AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue
        ]

        do {
            recorder = try AVAudioRecorder(url: url, settings: settings)
            recorder?.delegate = self
            recorder?.isMeteringEnabled = true
            recorder?.record()
            currentRecordingFilename = filename
            recordingDuration = 0
            audioLevels = Array(repeating: 0.12, count: 24)
            isRecording = true

            meterTimer?.invalidate()
            meterTimer = Timer.scheduledTimer(withTimeInterval: 0.08, repeats: true) { [weak self] _ in
                Task { @MainActor in
                    guard let self = self, let rec = self.recorder, rec.isRecording else { return }
                    rec.updateMeters()
                    self.recordingDuration = rec.currentTime
                    let power = rec.averagePower(forChannel: 0)
                    let normalized = CGFloat(max(0.1, min(1.0, (power + 50.0) / 50.0)))
                    self.audioLevels.removeFirst()
                    self.audioLevels.append(normalized)
                }
            }
        } catch {
            errorMessage = "录音启动失败，请重试"
        }
    }

    func stopRecording() -> AudioAttachment? {
        guard isRecording, let rec = recorder else { return nil }
        let duration = max(1.0, rec.currentTime)
        rec.stop()
        meterTimer?.invalidate()
        meterTimer = nil
        isRecording = false
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)

        guard let filename = currentRecordingFilename else { return nil }
        currentRecordingFilename = nil
        return AudioAttachment(filename: filename, duration: duration)
    }

    func togglePlayback(url: URL, filename: String) {
        if isPlaying && currentlyPlayingFile == filename {
            stopPlayback()
            return
        }
        stopPlayback()
        errorMessage = nil

        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .default)
            try session.setActive(true)

            player = try AVAudioPlayer(contentsOf: url)
            player?.delegate = self
            player?.prepareToPlay()
            playbackDuration = player?.duration ?? 0
            playbackCurrentTime = 0
            playbackProgress = 0
            currentlyPlayingFile = filename
            isPlaying = true
            player?.play()

            playbackTimer?.invalidate()
            playbackTimer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
                Task { @MainActor in
                    guard let self = self, let player = self.player else { return }
                    self.playbackCurrentTime = player.currentTime
                    self.playbackProgress = player.duration > 0 ? player.currentTime / player.duration : 0
                }
            }
        } catch {
            errorMessage = "无法播放该语音文件"
            stopPlayback()
        }
    }

    func stopPlayback() {
        player?.stop()
        player = nil
        playbackTimer?.invalidate()
        playbackTimer = nil
        isPlaying = false
        currentlyPlayingFile = nil
        playbackProgress = 0
        playbackCurrentTime = 0
    }

    nonisolated func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        Task { @MainActor in
            self.stopPlayback()
        }
    }
}
