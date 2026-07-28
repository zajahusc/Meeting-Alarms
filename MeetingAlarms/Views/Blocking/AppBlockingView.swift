import SwiftUI
import SwiftData

struct AppBlockingView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \BlockProfile.createdAt) private var profiles: [BlockProfile]

    var screenTimeManager: ScreenTimeManager
    var passcodeManager: PasscodeManager

    @State private var showCreateProfile = false
    @State private var profileToEdit: BlockProfile?
    @State private var showPasscodeEntry = false
    @State private var pendingToggleProfile: BlockProfile?
    @State private var passcodeInput = ""
    @State private var passcodeError = false
    @State private var showSetPasscode = false
    @State private var newPasscode = ""
    @State private var confirmPasscode = ""
    @State private var setPasscodeError = false

    var body: some View {
        NavigationStack {
            Group {
                switch screenTimeManager.authorizationStatus {
                case .notDetermined:
                    ContentUnavailableView {
                        Label("Screen Time Access", systemImage: "hourglass")
                    } description: {
                        Text("Grant Screen Time access to block apps during scheduled times.")
                    } actions: {
                        Button("Request Access") {
                            Task {
                                await screenTimeManager.requestAuthorization()
                            }
                        }
                        .buttonStyle(.borderedProminent)
                    }

                case .denied:
                    ContentUnavailableView(
                        "Access Denied",
                        systemImage: "lock.shield",
                        description: Text("Screen Time access was denied. Enable it in Settings → Screen Time to use app blocking.")
                    )

                case .approved:
                    if profiles.isEmpty {
                        ContentUnavailableView {
                            Label("No Block Profiles", systemImage: "shield.slash")
                        } description: {
                            Text("Create a profile to block distracting apps during specific times.")
                        } actions: {
                            Button("Create Profile") {
                                showCreateProfile = true
                            }
                            .buttonStyle(.borderedProminent)
                        }
                    } else {
                        profileList
                    }
                }
            }
            .navigationTitle("App Blocking")
            .toolbar {
                if screenTimeManager.authorizationStatus == .approved {
                    ToolbarItem(placement: .topBarLeading) {
                        Button {
                            if passcodeManager.isPasscodeSet {
                                showSetPasscode = true
                            } else {
                                showSetPasscode = true
                            }
                        } label: {
                            Image(systemName: passcodeManager.isPasscodeSet ? "lock.fill" : "lock.open")
                        }
                    }
                    if !profiles.isEmpty {
                        ToolbarItem(placement: .topBarTrailing) {
                            Button {
                                showCreateProfile = true
                            } label: {
                                Label("Add Profile", systemImage: "plus")
                            }
                        }
                    }
                }
            }
            .sheet(isPresented: $showCreateProfile) {
                CreateBlockProfileView(screenTimeManager: screenTimeManager)
            }
            .sheet(item: $profileToEdit) { profile in
                CreateBlockProfileView(
                    screenTimeManager: screenTimeManager,
                    existingProfile: profile
                )
            }
            .alert("Enter Passcode", isPresented: $showPasscodeEntry) {
                SecureField("Passcode", text: $passcodeInput)
                    .keyboardType(.numberPad)
                Button("Cancel", role: .cancel) {
                    passcodeInput = ""
                    pendingToggleProfile = nil
                }
                Button("Unlock") {
                    if passcodeManager.verify(passcodeInput) {
                        if let profile = pendingToggleProfile {
                            profile.isEnabled = false
                            screenTimeManager.removeShield(for: profile)
                        }
                        passcodeInput = ""
                        pendingToggleProfile = nil
                        passcodeError = false
                    } else {
                        passcodeError = true
                        passcodeInput = ""
                    }
                }
            } message: {
                Text(passcodeError ? "Wrong passcode. Try again." : "Enter your passcode to disable blocking.")
            }
            .alert("Set Passcode", isPresented: $showSetPasscode) {
                SecureField("New passcode", text: $newPasscode)
                    .keyboardType(.numberPad)
                SecureField("Confirm passcode", text: $confirmPasscode)
                    .keyboardType(.numberPad)
                Button("Cancel", role: .cancel) {
                    newPasscode = ""
                    confirmPasscode = ""
                    setPasscodeError = false
                }
                if passcodeManager.isPasscodeSet {
                    Button("Remove Passcode", role: .destructive) {
                        passcodeManager.removePasscode()
                        newPasscode = ""
                        confirmPasscode = ""
                    }
                }
                Button("Save") {
                    if !newPasscode.isEmpty && newPasscode == confirmPasscode {
                        passcodeManager.setPasscode(newPasscode)
                        newPasscode = ""
                        confirmPasscode = ""
                        setPasscodeError = false
                    } else {
                        setPasscodeError = true
                    }
                }
            } message: {
                Text(setPasscodeError ? "Passcodes didn't match. Try again." : "Set a numeric passcode to prevent easy disabling of blocks.")
            }
            .onAppear {
                screenTimeManager.checkAuthorization()
                screenTimeManager.reconcileAllProfiles(profiles)
            }
        }
    }

    private func handleToggle(profile: BlockProfile, enabled: Bool) {
        if enabled {
            profile.isEnabled = true
            if profile.isCurrentlyActive() {
                screenTimeManager.applyShield(for: profile)
            }
        } else {
            if passcodeManager.isPasscodeSet {
                pendingToggleProfile = profile
                passcodeError = false
                showPasscodeEntry = true
            } else {
                profile.isEnabled = false
                screenTimeManager.removeShield(for: profile)
            }
        }
    }

    private var profileList: some View {
        List {
            Section {
                let activeCount = profiles.filter { $0.isCurrentlyActive() }.count
                HStack {
                    Image(systemName: activeCount > 0 ? "shield.lefthalf.filled" : "shield")
                        .foregroundStyle(activeCount > 0 ? .red : .secondary)
                        .font(.title2)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(activeCount > 0 ? "Blocking Active" : "No Active Blocks")
                            .font(.headline)
                        Text("\(activeCount) of \(profiles.count) profile\(profiles.count == 1 ? "" : "s") active")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(.vertical, 4)
            }

            Section("Profiles") {
                ForEach(profiles) { profile in
                    BlockProfileRowView(
                        profile: profile,
                        onToggle: { enabled in
                            handleToggle(profile: profile, enabled: enabled)
                        },
                        onTap: {
                            profileToEdit = profile
                        }
                    )
                }
                .onDelete(perform: deleteProfiles)
            }
        }
    }

    private func deleteProfiles(at offsets: IndexSet) {
        for index in offsets {
            let profile = profiles[index]
            screenTimeManager.removeShield(for: profile)
            modelContext.delete(profile)
        }
    }
}
