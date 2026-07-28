import SwiftUI

struct BlockProfileRowView: View {
    let profile: BlockProfile
    var onToggle: (Bool) -> Void
    var onTap: () -> Void

    private var statusColor: Color {
        if !profile.isEnabled { return .gray.opacity(0.3) }
        if profile.isCurrentlyActive() { return .red }
        return .orange
    }

    private var statusLabel: String {
        if !profile.isEnabled { return "Off" }
        if profile.isCurrentlyActive() { return "Blocking" }
        return "Scheduled"
    }

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 12) {
                Circle()
                    .fill(statusColor)
                    .frame(width: 10, height: 10)

                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 6) {
                        Text(profile.name)
                            .font(.headline)
                            .foregroundStyle(.primary)

                        Text(statusLabel)
                            .font(.caption2)
                            .fontWeight(.semibold)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(statusColor.opacity(0.15))
                            .foregroundStyle(statusColor)
                            .clipShape(Capsule())
                    }

                    HStack(spacing: 6) {
                        Label("\(profile.selectedAppCount)", systemImage: "app.badge")
                        Text("·")
                        Text(profile.scheduleDescription)
                    }
                    .font(.caption)
                    .foregroundStyle(.secondary)
                }

                Spacer()

                Toggle("", isOn: Binding(
                    get: { profile.isEnabled },
                    set: { onToggle($0) }
                ))
                .labelsHidden()
            }
            .padding(.vertical, 4)
        }
    }
}
