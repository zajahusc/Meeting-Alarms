import SwiftUI

struct SoundPickerView: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var selectedSound: String
    @Binding var selectedSource: SoundSource
    @Binding var musicPersistentID: String?
    var soundManager: SoundManager

    var body: some View {
        NavigationStack {
            List {
                builtInSoundsSection
            }
            .navigationTitle("Alarm Sound")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        soundManager.stopSound()
                        dismiss()
                    }
                }
            }
        }
    }

    private var builtInSoundsSection: some View {
        Section("Built-in Sounds") {
            ForEach(SoundManager.bundledSounds, id: \.self) { sound in
                builtInSoundRow(sound)
            }
        }
    }

    private func builtInSoundRow(_ sound: String) -> some View {
        Button {
            selectedSound = sound
            selectedSource = .bundled
            musicPersistentID = nil
            soundManager.previewSound(named: sound, source: .bundled)
        } label: {
            HStack {
                Text(sound)
                    .foregroundStyle(.primary)
                Spacer()
                if soundManager.currentlyPlayingSound == sound && soundManager.isPlaying {
                    Image(systemName: "speaker.wave.2.fill")
                        .foregroundStyle(Color.accentColor)
                        .symbolEffect(.variableColor.iterative)
                }
                if selectedSound == sound && selectedSource == .bundled {
                    Image(systemName: "checkmark")
                        .foregroundStyle(Color.accentColor)
                }
            }
        }
    }
}
