import SwiftUI
import FamilyControls
import ManagedSettings

struct DumbPhoneView: View {
    var screenTimeManager: ScreenTimeManager
    var passcodeManager: PasscodeManager

    @State private var isDumbPhoneEnabled = false
    @State private var showPasscodeEntry = false
    @State private var passcodeInput = ""
    @State private var passcodeError = false
    @State private var activitySelection = FamilyActivitySelection()
    @State private var showAppPicker = false

    private let dumbPhoneStoreName = ManagedSettingsStore.Name(rawValue: "dumbphone")

    private var store: ManagedSettingsStore {
        ManagedSettingsStore(named: dumbPhoneStoreName)
    }

    private var selectedCount: Int {
        activitySelection.applicationTokens.count + activitySelection.categoryTokens.count
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 32) {
                Spacer()

                Image(systemName: isDumbPhoneEnabled ? "iphone.slash" : "iphone")
                    .font(.system(size: 80))
                    .foregroundStyle(isDumbPhoneEnabled ? .red : .secondary)
                    .symbolEffect(.bounce, value: isDumbPhoneEnabled)

                VStack(spacing: 8) {
                    Text(isDumbPhoneEnabled ? "Dumb Phone Mode Active" : "Dumb Phone Mode")
                        .font(.title.bold())

                    Text(isDumbPhoneEnabled
                         ? "Selected apps are blocked."
                         : "Block selected apps to minimize distractions.")
                        .font(.body)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 40)
                }

                if screenTimeManager.authorizationStatus == .approved {
                    Button {
                        showAppPicker = true
                    } label: {
                        HStack {
                            Label("Apps to Block", systemImage: "app.badge")
                                .foregroundStyle(.primary)
                            Spacer()
                            if selectedCount > 0 {
                                Text("\(selectedCount) selected")
                                    .foregroundStyle(.secondary)
                            } else {
                                Text("None")
                                    .foregroundStyle(.secondary)
                            }
                            Image(systemName: "chevron.right")
                                .foregroundStyle(.tertiary)
                                .font(.caption)
                        }
                        .padding()
                        .background(Color(.secondarySystemGroupedBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                    .buttonStyle(.plain)
                    .padding(.horizontal, 24)

                    Button {
                        if isDumbPhoneEnabled {
                            attemptDisable()
                        } else {
                            enableDumbPhone()
                        }
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: isDumbPhoneEnabled ? "lock.open.fill" : "lock.fill")
                            Text(isDumbPhoneEnabled ? "Disable Dumb Phone" : "Enable Dumb Phone")
                        }
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(isDumbPhoneEnabled ? Color.green : Color.red)
                        .foregroundStyle(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                    }
                    .padding(.horizontal, 40)
                    .disabled(selectedCount == 0 && !isDumbPhoneEnabled)
                } else if screenTimeManager.authorizationStatus == .notDetermined {
                    Button("Grant Screen Time Access") {
                        Task {
                            await screenTimeManager.requestAuthorization()
                        }
                    }
                    .buttonStyle(.borderedProminent)
                } else {
                    Text("Screen Time access denied. Enable it in Settings to use Dumb Phone mode.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 40)
                }

                Spacer()
            }
            .navigationTitle("Dumb Phone")
            .familyActivityPicker(
                isPresented: $showAppPicker,
                selection: $activitySelection
            )
            .onChange(of: activitySelection) { _, newValue in
                saveDumbPhoneSelection(newValue)
                if isDumbPhoneEnabled {
                    applyDumbPhoneShield()
                }
            }
            .alert("Enter Passcode", isPresented: $showPasscodeEntry) {
                SecureField("Passcode", text: $passcodeInput)
                    .keyboardType(.numberPad)
                Button("Cancel", role: .cancel) {
                    passcodeInput = ""
                    passcodeError = false
                }
                Button("Unlock") {
                    if passcodeManager.verify(passcodeInput) {
                        disableDumbPhone()
                        passcodeInput = ""
                        passcodeError = false
                    } else {
                        passcodeError = true
                        passcodeInput = ""
                    }
                }
            } message: {
                Text(passcodeError ? "Wrong passcode. Try again." : "Enter your passcode to disable Dumb Phone mode.")
            }
            .onAppear {
                loadDumbPhoneSelection()
                checkDumbPhoneState()
            }
        }
    }

    private func enableDumbPhone() {
        guard screenTimeManager.authorizationStatus == .approved else { return }
        applyDumbPhoneShield()
        isDumbPhoneEnabled = true
        UserDefaults.standard.set(true, forKey: "dumbPhoneEnabled")
    }

    private func applyDumbPhoneShield() {
        let selection = activitySelection
        store.shield.applications = selection.applicationTokens.isEmpty
            ? nil : selection.applicationTokens
        store.shield.applicationCategories = selection.categoryTokens.isEmpty
            ? nil : .specific(selection.categoryTokens)
        store.shield.webDomains = selection.webDomainTokens.isEmpty
            ? nil : selection.webDomainTokens
        store.shield.webDomainCategories = selection.categoryTokens.isEmpty
            ? nil : .specific(selection.categoryTokens)
    }

    private func attemptDisable() {
        if passcodeManager.isPasscodeSet {
            passcodeError = false
            showPasscodeEntry = true
        } else {
            disableDumbPhone()
        }
    }

    private func disableDumbPhone() {
        store.clearAllSettings()
        isDumbPhoneEnabled = false
        UserDefaults.standard.set(false, forKey: "dumbPhoneEnabled")
    }

    private func checkDumbPhoneState() {
        isDumbPhoneEnabled = UserDefaults.standard.bool(forKey: "dumbPhoneEnabled")
    }

    private func saveDumbPhoneSelection(_ selection: FamilyActivitySelection) {
        if let data = try? JSONEncoder().encode(selection) {
            UserDefaults.standard.set(data, forKey: "dumbPhoneAppSelection")
        }
    }

    private func loadDumbPhoneSelection() {
        if let data = UserDefaults.standard.data(forKey: "dumbPhoneAppSelection"),
           let selection = try? JSONDecoder().decode(FamilyActivitySelection.self, from: data) {
            activitySelection = selection
        }
    }
}
