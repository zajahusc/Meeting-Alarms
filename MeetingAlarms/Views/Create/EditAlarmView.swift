import SwiftUI
import SwiftData

struct EditAlarmView: View {
    @Environment(\.dismiss) private var dismiss

    let alarm: Alarm

    // Core
    @State private var title: String
    @State private var fireDate: Date

    // Time Zone
    @State private var lockTimeZone: Bool
    @State private var lockedTimeZoneID: String
    @State private var showTimeZonePicker = false

    // Repeat
    @State private var repeatType: RepeatType
    @State private var repeatInterval: Int
    @State private var selectedDays: Set<Int>
    @State private var dayOfMonth: Int

    // Lead time
    @State private var leadTimeMinutes: Int

    init(alarm: Alarm) {
        self.alarm = alarm

        let pattern = alarm.repeatPattern
        _title = State(initialValue: alarm.title)
        _fireDate = State(initialValue: alarm.fireDate)
        _lockTimeZone = State(initialValue: alarm.isTimeZoneLocked)
        _lockedTimeZoneID = State(initialValue: alarm.lockedTimeZoneID ?? TimeZone.current.identifier)
        _repeatType = State(initialValue: pattern?.type ?? .never)
        _repeatInterval = State(initialValue: pattern?.interval ?? 1)
        _selectedDays = State(initialValue: pattern?.daysOfWeek ?? [])
        _dayOfMonth = State(initialValue: pattern?.dayOfMonth ?? 1)
        _leadTimeMinutes = State(initialValue: alarm.leadTimeMinutes)
    }

    var body: some View {
        NavigationStack {
            Form {
                // MARK: - Details
                Section("Alarm Details") {
                    TextField("Title", text: $title)
                    DatePicker("Date & Time", selection: $fireDate)
                }

                // MARK: - Time Zone
                Section {
                    Toggle("Lock to Time Zone", isOn: $lockTimeZone)

                    if lockTimeZone {
                        Button {
                            showTimeZonePicker = true
                        } label: {
                            HStack {
                                Text("Time Zone")
                                    .foregroundStyle(.primary)
                                Spacer()
                                Text(TimeZone(identifier: lockedTimeZoneID)?.abbreviation() ?? lockedTimeZoneID)
                                    .foregroundStyle(.secondary)
                                Image(systemName: "chevron.right")
                                    .foregroundStyle(.tertiary)
                                    .font(.caption)
                            }
                        }
                    }
                } header: {
                    Text("Time Zone")
                } footer: {
                    if lockTimeZone {
                        Text("This alarm will always fire at the selected time in \(TimeZone(identifier: lockedTimeZoneID)?.abbreviation() ?? lockedTimeZoneID), regardless of your current location.")
                    }
                }

                // MARK: - Repeat
                Section("Repeat") {
                    Picker("Frequency", selection: $repeatType) {
                        ForEach(RepeatType.allCases, id: \.self) { type in
                            Text(type.rawValue).tag(type)
                        }
                    }

                    if repeatType != .never {
                        Stepper(
                            "Every \(repeatInterval) \(repeatUnitLabel)",
                            value: $repeatInterval,
                            in: 1...99
                        )
                    }

                    if repeatType == .weekly {
                        WeekdayPicker(selectedDays: $selectedDays)
                    }

                    if repeatType == .monthly {
                        Stepper("Day \(dayOfMonth) of month", value: $dayOfMonth, in: 1...31)
                    }
                }

                // MARK: - Lead Time
                Section {
                    Picker("Alert Timing", selection: $leadTimeMinutes) {
                        Text("At time of event").tag(0)
                        ForEach(1...30, id: \.self) { min in
                            Text("\(min) min before").tag(min)
                        }
                    }
                } header: {
                    Text("Alert Timing")
                } footer: {
                    if leadTimeMinutes > 0 {
                        Text("The alarm will go off \(leadTimeMinutes) minute\(leadTimeMinutes == 1 ? "" : "s") before the scheduled time.")
                    }
                }
            }
            .navigationTitle("Edit Alarm")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { saveChanges() }
                        .fontWeight(.semibold)
                        .disabled(title.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .sheet(isPresented: $showTimeZonePicker) {
                TimeZonePickerView(selectedTimeZoneID: $lockedTimeZoneID)
            }
        }
    }

    private var repeatUnitLabel: String {
        switch repeatType {
        case .never: return ""
        case .hourly: return repeatInterval == 1 ? "hour" : "hours"
        case .daily: return repeatInterval == 1 ? "day" : "days"
        case .weekly: return repeatInterval == 1 ? "week" : "weeks"
        case .monthly: return repeatInterval == 1 ? "month" : "months"
        }
    }

    private func saveChanges() {
        let trimmedTitle = title.trimmingCharacters(in: .whitespaces)
        guard !trimmedTitle.isEmpty else { return }

        alarm.title = trimmedTitle
        alarm.fireDate = fireDate
        alarm.leadTimeMinutes = leadTimeMinutes

        alarm.timeZoneMode = lockTimeZone
            ? .locked(identifier: lockedTimeZoneID)
            : .local

        if repeatType != .never {
            alarm.repeatPattern = RepeatPattern(
                type: repeatType,
                interval: repeatInterval,
                daysOfWeek: repeatType == .weekly ? selectedDays : [],
                dayOfMonth: repeatType == .monthly ? dayOfMonth : nil
            )
        } else {
            alarm.repeatPattern = nil
        }

        // Reschedule the notification with updated values
        NotificationManager.shared.cancelNotification(for: alarm.id)
        if alarm.isEnabled {
            NotificationManager.shared.scheduleAlarmNotification(for: alarm)
        }

        dismiss()
    }
}
