import Foundation
import AVFoundation
import MediaPlayer

@Observable
class SoundManager {
    private var audioPlayer: AVAudioPlayer?
    private let playerDelegate = SoundPlayerDelegate()
    var isPlaying = false
    var currentlyPlayingSound: String?

    /// Apple's built-in ringtones available on iOS (in /Library/Ringtones/)
    static let bundledSounds: [String] = [
        "Arpeggio",
        "Beacon",
        "Bulletin",
        "By The Seaside",
        "Chimes",
        "Circuit",
        "Constellation",
        "Cosmic",
        "Crystals",
        "Departure",
        "Hillside",
        "Illuminate",
        "Night Owl",
        "Opening",
        "Playtime",
        "Presto",
        "Radar",
        "Radiate",
        "Reflection",
        "Ripples",
        "Sencha",
        "Signal",
        "Silk",
        "Slow Rise",
        "Stargaze",
        "Summit",
        "Uplift"
    ]

    func configureAudioSession() {
        do {
            try AVAudioSession.sharedInstance().setCategory(
                .playback,
                mode: .default,
                options: []
            )
            try AVAudioSession.sharedInstance().setActive(true)
        } catch {
            print("Audio session error: \(error)")
        }
    }

    func playSound(named name: String, source: SoundSource, persistentID: String? = nil, loop: Bool = true) {
        stopSound()
        configureAudioSession()
        currentlyPlayingSound = name

        switch source {
        case .bundled:
            playBundledSound(named: name, loop: loop)
        case .musicLibrary:
            if let pid = persistentID {
                playMusicLibraryItem(persistentID: pid, loop: loop)
            } else {
                playBundledSound(named: "Reflection", loop: loop)
            }
        }
    }

    func playBundledSound(named name: String, loop: Bool = true) {
        guard let soundURL = Self.findSoundURL(named: name) else {
            AudioServicesPlayAlertSound(SystemSoundID(1005))
            isPlaying = true
            return
        }

        do {
            audioPlayer = try AVAudioPlayer(contentsOf: soundURL)
            audioPlayer?.delegate = playerDelegate
            audioPlayer?.numberOfLoops = loop ? -1 : 0
            audioPlayer?.volume = 1.0
            audioPlayer?.play()
            isPlaying = true
        } catch {
            print("Audio playback error: \(error)")
            AudioServicesPlayAlertSound(SystemSoundID(1005))
            isPlaying = true
        }
    }

    /// Searches system ringtones, then app bundle, then Library/Sounds
    static func findSoundURL(named name: String) -> URL? {
        let extensions = ["m4r", "caf", "m4a", "mp3", "wav", "aiff"]

        // 1. System ringtones (/Library/Ringtones/)
        for ext in extensions {
            let filePath = "/Library/Ringtones/\(name).\(ext)"
            if FileManager.default.fileExists(atPath: filePath) {
                return URL(fileURLWithPath: filePath)
            }
        }

        // 2. App bundle
        for ext in extensions {
            if let found = Bundle.main.url(forResource: name, withExtension: ext) {
                return found
            }
        }

        // 3. App's Library/Sounds directory
        let libSoundsDir = FileManager.default.urls(for: .libraryDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Sounds", isDirectory: true)
        for ext in extensions {
            let fileURL = libSoundsDir.appendingPathComponent("\(name).\(ext)")
            if FileManager.default.fileExists(atPath: fileURL.path) {
                return fileURL
            }
        }

        return nil
    }

    /// Copies the system ringtone into Library/Sounds/ so UNNotificationSound can use it.
    /// Returns the filename on success.
    @discardableResult
    static func ensureNotificationSound(named name: String) -> String? {
        let soundsDir = FileManager.default.urls(for: .libraryDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Sounds", isDirectory: true)
        try? FileManager.default.createDirectory(at: soundsDir, withIntermediateDirectories: true)

        let extensions = ["m4r", "caf", "m4a"]
        for ext in extensions {
            let destFile = "\(name).\(ext)"
            let destURL = soundsDir.appendingPathComponent(destFile)

            // Already copied
            if FileManager.default.fileExists(atPath: destURL.path) {
                return destFile
            }

            // Try to copy from system ringtones
            let sourcePath = "/Library/Ringtones/\(name).\(ext)"
            if FileManager.default.fileExists(atPath: sourcePath) {
                do {
                    try FileManager.default.copyItem(
                        at: URL(fileURLWithPath: sourcePath),
                        to: destURL
                    )
                    return destFile
                } catch {
                    print("Failed to copy ringtone '\(name)': \(error)")
                }
            }
        }

        return nil
    }

    /// Pre-copies system ringtones to Library/Sounds/ for notification use.
    static func prepareNotificationSounds() {
        DispatchQueue.global(qos: .utility).async {
            for sound in bundledSounds {
                _ = ensureNotificationSound(named: sound)
            }
        }
    }

    func playMusicLibraryItem(persistentID: String, loop: Bool = true) {
        guard let numericID = UInt64(persistentID) else {
            playBundledSound(named: "Reflection", loop: loop)
            return
        }

        let query = MPMediaQuery.songs()
        let predicate = MPMediaPropertyPredicate(
            value: NSNumber(value: numericID),
            forProperty: MPMediaItemPropertyPersistentID
        )
        query.addFilterPredicate(predicate)

        guard let item = query.items?.first,
              let assetURL = item.assetURL else {
            playBundledSound(named: "Reflection", loop: loop)
            return
        }

        do {
            audioPlayer = try AVAudioPlayer(contentsOf: assetURL)
            audioPlayer?.numberOfLoops = loop ? -1 : 0
            audioPlayer?.volume = 1.0
            audioPlayer?.play()
            isPlaying = true
        } catch {
            print("Music playback error: \(error)")
            playBundledSound(named: "Reflection", loop: loop)
        }
    }

    func stopSound() {
        audioPlayer?.stop()
        audioPlayer = nil
        isPlaying = false
        currentlyPlayingSound = nil
    }

    func previewSound(named name: String, source: SoundSource, persistentID: String? = nil) {
        playSound(named: name, source: source, persistentID: persistentID, loop: false)
    }
}

// MARK: - AVAudioPlayer Delegate

private class SoundPlayerDelegate: NSObject, AVAudioPlayerDelegate {
    func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
    }
}
