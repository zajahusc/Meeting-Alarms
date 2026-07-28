import SwiftUI
import SwiftData
import FamilyControls

struct CreateBlockProfileView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    var screenTimeManager: ScreenTimeManager
    var existingProfile: BlockProfile?

    @State private var name = ""
    @State private var activitySelection = FamilyActivitySelection()
    @State private var scheduleType: BlockScheduleType = .always
    @State private var selectedDays: Set<Int> = []
    @State private var startTime = Calendar.current.date(from: DateComponents(hour: 9, minute: 0)) ?? Date()
    @State private var endTime = Calendar.current.date(from: DateComponents(hour: 17, minute: 0)) ?? Date()
    @State private var isEnabled = true
    @State private var showAppPicker = false

    private var isEditing: Bool { existingProfile != nil }

    private var isValid: Bool {
        !name.trimmingCharacters(in: .whitespaces).isEmpty
            && (!activitySelection.applicationTokens.isEmpty
                || !activitySelection.categoryTokens.isEmpty)
    }

    private let dayLabels = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]

    var body: some View {
        NavigationStack {
            Form {
                nameSection
                appsSection
                scheduleSection
                infoSection

                if isEditing {
                    Section {
                        Button("Delete Profile", role: .destructive) {
                            if let profile = existingProfile {
                                screenTimeManager.removeShield(for: profile)
                                modelContext.delete(profile)
                            }
                            dismiss()
                        }
                    }
                }
            }
            .navigationTitle(isEditing ? "Edit Profile" : "New Block Profile")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        saveProfile()
                        dismiss()
                    }
                    .disabled(!isValid)
                }
            }
            .familyActivityPicker(
                isPresented: $showAppPicker,
                selection: $activitySelection
            )
            .onAppear {
                loadExistingProfile()
            }
        }
    }

    // MARK: - Sections

    private var nameSection: some View {
        Section("Profile Name") {
            TextField("e.g. Work Focus, Sleep Mode", text: $name)
        }
    }

    private var appsSection: some View {
        Section {
            Button {
                showAppPicker = true
            } label: {
                HStack {
                    Label("Select Apps to Block", systemImage: "app.badge")
                        .foregroundStyle(.primary)
                    Spacer()
                    let count = activitySelection.applicationTokens.count
                        + activitySelection.categoryTokens.count
                    if count > 0 {
                        Text("\(count) selected")
                            .foregroundStyle(.secondary)
                    }
                    Image(systemName: "chevron.right")
                        .foregroundStyle(.tertiary)
                        .font(.caption)
                }
            }
        } header: {
            Text("Apps & Categories")
        } footer: {
            Text("Choose which apps and categories will be blocked when this profile is active.")
        }
    }

    private var scheduleSection: some View {
        Section("Schedule") {
            Picker("Block Type", selection: $scheduleType) {
                ForEach(BlockScheduleType.allCases, id: \.self) { type in
                    Text(type.rawValue).tag(type)
                }
            }
            .pickerStyle(.segmented)

            if scheduleType == .scheduled {
                dayPicker
                DatePicker("Start Time", selection: $startTime, displayedComponents: .hourAndMinute)
                DatePicker("End Time", selection: $endTime, displayedComponents: .hourAndMinute)
            }
        }
    }

    private var dayPicker: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Days")
                .font(.subheadline)
                .foregroundStyle(.secondary)

            HStack(spacing: 6) {
                ForEach(0..<7, id: \.self) { index in
                    let day = index + 1
                    Button {
                        if selectedDays.contains(day) {
                            selectedDays.remove(day)
                        } else {
                            selectedDays.insert(day)
                        }
                    } label: {
                        Text(dayLabels[index])
                            .font(.caption)
                            .fontWeight(.medium)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                            .background(
                                selectedDays.contains(day)
                                    ? Color.accentColor
                                    : Color(.systemGray5)
                            )
                            .foregroundStyle(
                                selectedDays.contains(day) ? .white : .primary
                            )
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                    }
                    .buttonStyle(.plain)
                }
            }

            if selectedDays.isEmpty {
                Text("No days selected = every day")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 4)
    }

    @ViewBuilder
    private var infoSection: some View {
        if scheduleType == .always {
            Section {
            } footer: {
                Text("This profile will block selected apps at all times while enabled. Toggle it off from the main list to unblock.")
            }
        }
    }

    // MARK: - Load / Save

    private func loadExistingProfile() {
        guard let profile = existingProfile else { return }
        name = profile.name
        activitySelection = profile.appSelection
        scheduleType = profile.scheduleType
        selectedDays = Set(profile.scheduleDays)
        isEnabled = profile.isEnabled

        let cal = Calendar.current
        startTime = cal.date(from: DateComponents(hour: profile.startHour, minute: profile.startMinute)) ?? startTime
        endTime = cal.date(from: DateComponents(hour: profile.endHour, minute: profile.endMinute)) ?? endTime
    }

    private func saveProfile() {
        let cal = Calendar.current
        let startComponents = cal.dateComponents([.hour, .minute], from: startTime)
        let endComponents = cal.dateComponents([.hour, .minute], from: endTime)

        let profile = existingProfile ?? BlockProfile(name: name)
        profile.name = name.trimmingCharacters(in: .whitespaces)
        profile.isEnabled = isEnabled
        profile.appSelection = activitySelection
        profile.scheduleType = scheduleType
        profile.scheduleDays = Array(selectedDays)
        profile.startHour = startComponents.hour ?? 9
        profile.startMinute = startComponents.minute ?? 0
        profile.endHour = endComponents.hour ?? 17
        profile.endMinute = endComponents.minute ?? 0

        if existingProfile == nil {
            modelContext.insert(profile)
        }

        if profile.isCurrentlyActive() {
            screenTimeManager.applyShield(for: profile)
        } else {
            screenTimeManager.removeShield(for: profile)
        }
    }
}
