import SwiftUI

struct AppLockView: View {
    @EnvironmentObject private var store: DiaryStore
    @EnvironmentObject private var lockManager: AppLockManager
    @Environment(\.palette) private var palette

    @State private var enteredPIN: String = ""
    @State private var shakeOffset: CGFloat = 0

    var body: some View {
        ZStack {
            palette.background.ignoresSafeArea()

            // Subtle decorative ambient glow
            Circle()
                .fill(palette.accent.opacity(0.16))
                .frame(width: 280, height: 280)
                .blur(radius: 60)
                .offset(x: -90, y: -260)

            Circle()
                .fill(palette.accentSecondary.opacity(0.16))
                .frame(width: 260, height: 260)
                .blur(radius: 60)
                .offset(x: 110, y: 260)

            VStack(spacing: 28) {
                Spacer()

                VStack(spacing: 14) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 24, style: .continuous)
                            .fill(palette.heroGradient)
                            .frame(width: 72, height: 72)
                            .shadow(color: palette.accent.opacity(0.32), radius: 14, x: 0, y: 8)
                        Image(systemName: "lock.fill")
                            .font(.system(size: 30, weight: .semibold))
                            .foregroundColor(palette.onAccent)
                    }

                    Text("拾光日记已锁定")
                        .font(.system(size: 24, weight: .bold, design: .serif))
                        .foregroundColor(palette.primaryText)

                    Text("请输入密码或使用 \(lockManager.biometricTypeName) 解锁")
                        .font(.system(size: 14))
                        .foregroundColor(palette.secondaryText)
                }

                // PIN Dots
                HStack(spacing: 18) {
                    ForEach(0..<4, id: \.self) { index in
                        Circle()
                            .fill(index < enteredPIN.count ? palette.accent : Color.clear)
                            .frame(width: 15, height: 15)
                            .overlay(
                                Circle()
                                    .stroke(index < enteredPIN.count ? palette.accent : palette.secondaryText.opacity(0.45), lineWidth: 1.8)
                            )
                    }
                }
                .offset(x: shakeOffset)
                .padding(.top, 4)

                if let err = lockManager.authError {
                    Text(err)
                        .font(.system(size: 13))
                        .foregroundColor(.red)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 32)
                } else {
                    Text(" ")
                        .font(.system(size: 13))
                }

                // Numeric keypad
                if store.settings.pinHash != nil {
                    VStack(spacing: 16) {
                        ForEach([[1, 2, 3], [4, 5, 6], [7, 8, 9]], id: \.self) { row in
                            HStack(spacing: 24) {
                                ForEach(row, id: \.self) { digit in
                                    keypadButton("\(digit)") { appendDigit("\(digit)") }
                                }
                            }
                        }

                        HStack(spacing: 24) {
                            // Biometric button
                            Button {
                                lockManager.authenticateWithBiometrics()
                            } label: {
                                Image(systemName: lockManager.biometricSymbol)
                                    .font(.system(size: 24, weight: .medium))
                                    .foregroundColor(palette.accent)
                                    .frame(width: 72, height: 72)
                            }
                            .opacity(store.settings.useBiometrics ? 1 : 0)
                            .disabled(!store.settings.useBiometrics)

                            keypadButton("0") { appendDigit("0") }

                            Button {
                                if !enteredPIN.isEmpty { enteredPIN.removeLast() }
                            } label: {
                                Image(systemName: "delete.left")
                                    .font(.system(size: 22, weight: .medium))
                                    .foregroundColor(palette.primaryText)
                                    .frame(width: 72, height: 72)
                            }
                        }
                    }
                } else {
                    Button {
                        lockManager.authenticateWithBiometrics()
                    } label: {
                        Label("使用 \(lockManager.biometricTypeName) 解锁", systemImage: lockManager.biometricSymbol)
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundColor(palette.onAccent)
                            .padding(.horizontal, 28)
                            .padding(.vertical, 14)
                            .background(palette.accent)
                            .clipShape(Capsule())
                    }
                }

                Spacer()
            }
            .padding()
        }
        .onAppear {
            if store.settings.useBiometrics {
                lockManager.authenticateWithBiometrics()
            }
        }
    }

    private func keypadButton(_ title: String, action: @escaping () -> Void) -> some View {
        Button {
            let impact = UIImpactFeedbackGenerator(style: .light)
            impact.impactOccurred()
            action()
        } label: {
            Text(title)
                .font(.system(size: 28, weight: .medium, design: .rounded))
                .foregroundColor(palette.primaryText)
                .frame(width: 72, height: 72)
                .background(palette.surface)
                .clipShape(Circle())
                .overlay(Circle().stroke(palette.border.opacity(0.6), lineWidth: 0.8))
                .shadow(color: Color.black.opacity(0.04), radius: 6, x: 0, y: 3)
        }
    }

    private func appendDigit(_ digit: String) {
        guard enteredPIN.count < 4 else { return }
        enteredPIN.append(digit)
        if enteredPIN.count == 4 {
            let ok = lockManager.verifyPIN(enteredPIN, storedHash: store.settings.pinHash)
            if !ok {
                let notify = UINotificationFeedbackGenerator()
                notify.notificationOccurred(.error)
                withAnimation(.linear(duration: 0.06).repeatCount(5, autoreverses: true)) {
                    shakeOffset = 10
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                    shakeOffset = 0
                    enteredPIN = ""
                }
            }
        }
    }
}
