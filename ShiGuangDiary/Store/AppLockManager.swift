import Foundation
import LocalAuthentication
import CryptoKit
import SwiftUI

@MainActor
final class AppLockManager: ObservableObject {
    @Published var isUnlocked: Bool = true
    @Published var authError: String?

    func configureInitialState(settings: AppSettings) {
        if settings.appLockEnabled {
            isUnlocked = false
        } else {
            isUnlocked = true
        }
    }

    func lockIfNeeded(settings: AppSettings) {
        if settings.appLockEnabled {
            isUnlocked = false
        }
    }

    var biometricTypeName: String {
        let context = LAContext()
        var error: NSError?
        guard context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error) else {
            return "生物识别"
        }
        switch context.biometryType {
        case .faceID: return "Face ID"
        case .touchID: return "Touch ID"
        case .opticID: return "Optic ID"
        default: return "生物识别"
        }
    }

    var biometricSymbol: String {
        let context = LAContext()
        var error: NSError?
        guard context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error) else {
            return "lock.shield.fill"
        }
        switch context.biometryType {
        case .faceID: return "faceid"
        case .touchID: return "touchid"
        default: return "lock.shield.fill"
        }
    }

    func canUseBiometrics() -> Bool {
        let context = LAContext()
        var error: NSError?
        return context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error)
    }

    func authenticateWithBiometrics(reason: String = "解锁「拾光日记」以查看私密记录") {
        let context = LAContext()
        var error: NSError?
        guard context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error) else {
            authError = "当前设备未开启生物识别，请输入 4 位密码"
            return
        }
        authError = nil
        context.evaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, localizedReason: reason) { [weak self] success, evalError in
            Task { @MainActor in
                if success {
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) {
                        self?.isUnlocked = true
                    }
                } else if let evalError = evalError {
                    self?.authError = evalError.localizedDescription
                }
            }
        }
    }

    func verifyPIN(_ pin: String, storedHash: String?) -> Bool {
        guard let storedHash = storedHash else { return false }
        let matched = Self.hashPIN(pin) == storedHash
        if matched {
            authError = nil
            withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) {
                isUnlocked = true
            }
        } else {
            authError = "密码不正确，请重试"
        }
        return matched
    }

    static func hashPIN(_ pin: String) -> String {
        let salted = "shiguang_diary_v1_" + pin
        let digest = SHA256.hash(data: Data(salted.utf8))
        return digest.map { String(format: "%02x", $0) }.joined()
    }
}
