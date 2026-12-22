import SwiftUI

struct AudioRecorderPanel: View {
    @Environment(\.palette) private var palette
    @ObservedObject var manager: AudioRecorderManager
    let audioDirectory: URL
    let onFinish: (AudioAttachment) -> Void

    var body: some View {
        VStack(spacing: 12) {
            if manager.isRecording {
                HStack(spacing: 12) {
                    // Pulsing record dot
                    Circle()
                        .fill(Color.red)
                        .frame(width: 10, height: 10)
                        .opacity(0.9)

                    // Live waveform bars
                    HStack(spacing: 3) {
                        ForEach(Array(manager.audioLevels.enumerated()), id: \.offset) { _, level in
                            Capsule()
                                .fill(palette.accent)
                                .frame(width: 3, height: max(4, level * 28))
                                .animation(.easeOut(duration: 0.08), value: level)
                        }
                    }
                    .frame(height: 30)

                    Spacer()

                    Text(DiaryDateFormatter.formatDuration(manager.recordingDuration))
                        .font(.system(size: 14, weight: .semibold, design: .monospaced))
                        .foregroundColor(palette.primaryText)

                    Button {
                        if let attachment = manager.stopRecording() {
                            onFinish(attachment)
                        }
                    } label: {
                        Image(systemName: "stop.circle.fill")
                            .font(.system(size: 32))
                            .foregroundColor(.red)
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(palette.surfaceElevated)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            } else {
                Button {
                    manager.startRecording(directory: audioDirectory)
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "mic.fill")
                            .font(.system(size: 14, weight: .semibold))
                        Text("录制语音备忘录")
                            .font(.system(size: 14, weight: .semibold))
                        Spacer()
                        Image(systemName: "waveform")
                            .font(.system(size: 14))
                            .foregroundColor(palette.accent.opacity(0.75))
                    }
                    .foregroundColor(palette.accent)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 11)
                    .background(palette.accent.opacity(0.1))
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
            }

            if let err = manager.errorMessage {
                Text(err)
                    .font(.system(size: 12))
                    .foregroundColor(.red)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }
}

struct AudioAttachmentRow: View {
    @Environment(\.palette) private var palette
    @ObservedObject var manager: AudioRecorderManager
    let attachment: AudioAttachment
    let fileURL: URL
    var onDelete: (() -> Void)? = nil

    private var isThisPlaying: Bool {
        manager.isPlaying && manager.currentlyPlayingFile == attachment.filename
    }

    var body: some View {
        HStack(spacing: 12) {
            Button {
                manager.togglePlayback(url: fileURL, filename: attachment.filename)
            } label: {
                ZStack {
                    Circle()
                        .fill(palette.accent)
                        .frame(width: 36, height: 36)
                    Image(systemName: isThisPlaying ? "pause.fill" : "play.fill")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(palette.onAccent)
                }
            }

            VStack(alignment: .leading, spacing: 5) {
                HStack {
                    Text("语音备忘录")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(palette.primaryText)
                    Spacer()
                    Text(isThisPlaying
                         ? "\(DiaryDateFormatter.formatDuration(manager.playbackCurrentTime)) / \(DiaryDateFormatter.formatDuration(attachment.duration))"
                         : DiaryDateFormatter.formatDuration(attachment.duration))
                        .font(.system(size: 11, weight: .medium, design: .monospaced))
                        .foregroundColor(palette.secondaryText)
                }

                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(palette.border)
                            .frame(height: 5)
                        Capsule()
                            .fill(palette.accent)
                            .frame(width: geo.size.width * (isThisPlaying ? manager.playbackProgress : 0), height: 5)
                    }
                }
                .frame(height: 5)
            }

            if let onDelete = onDelete {
                Button(action: onDelete) {
                    Image(systemName: "trash")
                        .font(.system(size: 13))
                        .foregroundColor(palette.secondaryText)
                        .padding(6)
                }
            }
        }
        .padding(12)
        .background(palette.surfaceElevated)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}
