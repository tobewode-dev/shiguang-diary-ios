import Foundation
import Speech
import AVFoundation

@MainActor
final class SpeechDictationManager: ObservableObject {
    @Published var isListening = false
    @Published var liveTranscript = ""
    @Published var errorMessage: String?

    private let audioEngine = AVAudioEngine()
    private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
    private var recognitionTask: SFSpeechRecognitionTask?
    private let speechRecognizer = SFSpeechRecognizer(locale: Locale(identifier: "zh-CN")) ?? SFSpeechRecognizer()

    func startDictation(onPartialText: @escaping (String) -> Void) {
        guard !isListening else { return }
        errorMessage = nil
        liveTranscript = ""

        SFSpeechRecognizer.requestAuthorization { [weak self] authStatus in
            Task { @MainActor in
                guard let self = self else { return }
                switch authStatus {
                case .authorized:
                    AVAudioApplication.requestRecordPermission { [weak self] granted in
                        Task { @MainActor in
                            guard let self = self else { return }
                            if granted {
                                self.beginRecognition(onPartialText: onPartialText)
                            } else {
                                self.errorMessage = "请在系统设置中允许麦克风权限"
                            }
                        }
                    }
                case .denied, .restricted:
                    self.errorMessage = "请在系统设置中开启语音识别权限"
                case .notDetermined:
                    self.errorMessage = "未能获取语音识别授权"
                @unknown default:
                    self.errorMessage = "当前设备暂不支持语音听写"
                }
            }
        }
    }

    private func beginRecognition(onPartialText: @escaping (String) -> Void) {
        guard let recognizer = speechRecognizer, recognizer.isAvailable else {
            errorMessage = "语音识别服务暂时不可用，请检查网络或稍后再试"
            return
        }

        stopDictation()

        let session = AVAudioSession.sharedInstance()
        do {
            try session.setCategory(.record, mode: .measurement, options: .duckOthers)
            try session.setActive(true, options: .notifyOthersOnDeactivation)
        } catch {
            errorMessage = "无法启动音频会话"
            return
        }

        let request = SFSpeechAudioBufferRecognitionRequest()
        request.shouldReportPartialResults = true
        self.recognitionRequest = request

        let inputNode = audioEngine.inputNode
        let recordingFormat = inputNode.outputFormat(forBus: 0)
        inputNode.removeTap(onBus: 0)
        inputNode.installTap(onBus: 0, bufferSize: 1024, format: recordingFormat) { [weak request] buffer, _ in
            request?.append(buffer)
        }

        audioEngine.prepare()
        do {
            try audioEngine.start()
            isListening = true
        } catch {
            inputNode.removeTap(onBus: 0)
            errorMessage = "录音引擎启动失败"
            return
        }

        recognitionTask = recognizer.recognitionTask(with: request) { [weak self] result, error in
            Task { @MainActor in
                guard let self = self else { return }
                if let result = result {
                    let text = result.bestTranscription.formattedString
                    self.liveTranscript = text
                    onPartialText(text)
                }
                if error != nil || (result?.isFinal ?? false) {
                    self.stopDictation()
                }
            }
        }
    }

    func stopDictation() {
        if audioEngine.isRunning {
            audioEngine.stop()
            audioEngine.inputNode.removeTap(onBus: 0)
        }
        recognitionRequest?.endAudio()
        recognitionRequest = nil
        recognitionTask?.cancel()
        recognitionTask = nil
        isListening = false
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }
}
