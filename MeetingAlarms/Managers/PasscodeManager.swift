import Foundation
import CryptoKit
import Observation

@Observable
class PasscodeManager {
    private static let passcodeKey = "com.meetingalarms.passcodeHash"

    var isPasscodeSet: Bool {
        UserDefaults.standard.string(forKey: Self.passcodeKey) != nil
    }

    func setPasscode(_ code: String) {
        let hash = hash(code)
        UserDefaults.standard.set(hash, forKey: Self.passcodeKey)
    }

    func verify(_ code: String) -> Bool {
        guard let stored = UserDefaults.standard.string(forKey: Self.passcodeKey) else {
            return false
        }
        return hash(code) == stored
    }

    func removePasscode() {
        UserDefaults.standard.removeObject(forKey: Self.passcodeKey)
    }

    private func hash(_ code: String) -> String {
        let data = Data(code.utf8)
        let digest = SHA256.hash(data: data)
        return digest.map { String(format: "%02x", $0) }.joined()
    }
}
