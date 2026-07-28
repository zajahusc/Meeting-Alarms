import SwiftUI
import SwiftData

struct SettingsView: View {
    var soundManager: SoundManager
    var calendarManager: CalendarManager
    var alarmScheduler: AlarmScheduler

    @AppStorage("defaultSound") private var defaultSound = "Reflection"
    @AppStorage("defaultLeadTimeMinutes") private var defaultLeadTime = 0
    @AppStorage("syncLookAheadDays") private var syncDays = 7
    @State private var showSoundPicker = false

    var body: some View {
        NavigationStack {
            Form {
                Section("Calendars") {
                    NavigationLink {
                        CalendarSelectionView(
                            calendarManager: calendarManager,
                            alarmScheduler: alarmScheduler
                        )
                    } label: {
                        Label("Manage Calendars", systemImage: "calendar")
                    }
                }

                Section("Default Alarm Sound") {
                    Button {
                        showSoundPicker = true
                    } label: {
                        HStack {
                            Text("Sound")
                                .foregroundStyle(.primary)
                            Spacer()
                            Text(defaultSound)
                                .foregroundStyle(.secondary)
                            Image(systemName: "chevron.right")
                                .foregroundStyle(.tertiary)
                                .font(.caption)
                        }
                    }
                }

                Section {
                    Picker("Default Alert Timing", selection: $defaultLeadTime) {
                        Text("At time of event").tag(0)
                        ForEach(1...30, id: \.self) { min in
                            Text("\(min) min before").tag(min)
                        }
                    }
                } header: {
                    Text("Default Alert Timing")
                } footer: {
                    Text("New synced calendar alarms will use this lead time by default.")
                }

                Section {
                    Stepper("Look ahead: \(syncDays) days", value: $syncDays, in: 1...30)
                } header: {
                    Text("Calendar Sync")
                } footer: {
                    Text("How far ahead to fetch calendar events and create alarms.")
                }

                Section("Notifications") {
                    Button("Reset All Scheduled Notifications") {
                        NotificationManager.shared.cancelAllNotifications()
                    }
                    .foregroundStyle(.red)
                }

                Section("About") {
                    HStack {
                        Text("Version")
                        Spacer()
                        Text("1.0.0")
                            .foregroundStyle(.secondary)
                    }

                    HStack {
                        Text("Minimum iOS")
                        Spacer()
                        Text("17.0")
                            .foregroundStyle(.secondary)
                    }
                }

                Section {
                    // Empty but informational
                } footer: {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Tips")
                            .fontWeight(.semibold)
                        Text("• Synced alarms auto-update when calendar events change.")
                        Text("• Alarms locked to a time zone will fire at that time zone's local time, even if you travel.")
                        Text("• For alarms to fire reliably in the background, keep notifications enabled in iOS Settings.")
                    }
                    .font(.caption)
                }
            }
            .navigationTitle("Settings")
            .sheet(isPresented: $showSoundPicker) {
                DefaultSoundPickerView(
                    selectedSound: $defaultSound,
                    soundManager: soundManager
                )
            }
        }
    }
}

// MARK: - Default Sound Picker with Preview

struct DefaultSoundPickerView: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var selectedSound: String
    var soundManager: SoundManager

    var body: some View {
        NavigationStack {
            List {
                Section("Built-in Sounds") {
                    ForEach(SoundManager.bundledSounds, id: \.self) { sound in
                        Button {
                            selectedSound = sound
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
                                if selectedSound == sound {
                                    Image(systemName: "checkmark")
                                        .foregroundStyle(Color.accentColor)
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("Default Sound")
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
}
