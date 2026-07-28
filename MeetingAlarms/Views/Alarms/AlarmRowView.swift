import SwiftUI

struct AlarmRowView: View {
    let alarm: Alarm
    var onToggle: ((Bool) -> Void)?

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(alarm.title)
                    .font(.headline)
                    .lineLimit(1)

                // Time + time zone indicator
                HStack(spacing: 8) {
                    Text(alarm.formattedTime)
                        .font(.system(.title2, design: .rounded, weight: .light))

                    if alarm.isTimeZoneLocked, let tzID = alarm.lockedTimeZoneID {
                        Text(TimeZone(identifier: tzID)?.abbreviation() ?? tzID)
                            .font(.caption)
                            .fontWeight(.medium)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(.ultraThinMaterial)
                            .clipShape(Capsule())
                    }
                }

                // Metadata row
                HStack(spacing: 10) {
                    if let pattern = alarm.repeatPattern, pattern.type != .never {
                        Label(pattern.description, systemImage: "repeat")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    if let calName = alarm.calendarName {
                        HStack(spacing: 4) {
                            Circle()
                                .fill(Color(hex: alarm.calendarColorHex ?? "#007AFF"))
                                .frame(width: 8, height: 8)
                            Text(calName)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }

                    if alarm.leadTimeMinutes > 0 {
                        Label("\(alarm.leadTimeMinutes) min early", systemImage: "clock.arrow.circlepath")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }

            Spacer()

            if let onToggle = onToggle {
                Toggle("", isOn: Binding(
                    get: { alarm.isEnabled },
                    set: { onToggle($0) }
                ))
                .labelsHidden()
            }
        }
        .padding(.vertical, 4)
    }
}

// MARK: - Color from Hex

extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3:
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6:
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8:
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, 0, 122, 255)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}
