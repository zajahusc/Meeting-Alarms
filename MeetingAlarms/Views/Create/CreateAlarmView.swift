import SwiftUI
import SwiftData

struct CreateAlarmView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    // Core
    @State private var title = ""
    @State private var fireDate = Date()

    // Time Zone
    @State private var lockTimeZone = false
    @State private var lockedTimeZoneID: String = TimeZone.current.identifier
    @State private var showTimeZonePicker = false

    // Repeat
    @State private var repeatType: RepeatType = .never
    @State private var repeatInterval: Int = 1
    @State private var selectedDays: Set<Int> = []
    @State private var dayOfMonth: Int = 1

    // Lead time
    @State private var leadTimeMinutes: Int = 0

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
            .navigationTitle("New Alarm")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { saveAlarm() }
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

    private func saveAlarm() {
        let trimmedTitle = title.trimmingCharacters(in: .whitespaces)
        guard !trimmedTitle.isEmpty else { return }

        var pattern: RepeatPattern?
        if repeatType != .never {
            pattern = RepeatPattern(
                type: repeatType,
                interval: repeatInterval,
                daysOfWeek: repeatType == .weekly ? selectedDays : [],
                dayOfMonth: repeatType == .monthly ? dayOfMonth : nil
            )
        }

        let tzMode: TimeZoneMode = lockTimeZone
            ? .locked(identifier: lockedTimeZoneID)
            : .local

        let alarm = Alarm(
            title: trimmedTitle,
            fireDate: fireDate,
            source: .custom,
            timeZoneMode: tzMode,
            repeatPattern: pattern,
            leadTimeMinutes: leadTimeMinutes
        )

        modelContext.insert(alarm)
        NotificationManager.shared.scheduleAlarmNotification(for: alarm)
        dismiss()
    }
}

// MARK: - Weekday Picker

struct WeekdayPicker: View {
    @Binding var selectedDays: Set<Int>

    // Calendar weekdays: 1=Sun, 2=Mon, 3=Tue, 4=Wed, 5=Thu, 6=Fri, 7=Sat
    private let days: [(id: Int, label: String)] = [
        (2, "M"), (3, "T"), (4, "W"), (5, "T"), (6, "F"), (7, "S"), (1, "S")
    ]

    var body: some View {
        HStack(spacing: 8) {
            ForEach(days, id: \.id) { day in
                Button {
                    if selectedDays.contains(day.id) {
                        selectedDays.remove(day.id)
                    } else {
                        selectedDays.insert(day.id)
                    }
                } label: {
                    Text(day.label)
                        .font(.system(.callout, weight: .medium))
                        .frame(width: 36, height: 36)
                        .background(selectedDays.contains(day.id) ? Color.accentColor : Color(.systemGray5))
                        .foregroundStyle(selectedDays.contains(day.id) ? .white : .primary)
                        .clipShape(Circle())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.vertical, 4)
    }
}
