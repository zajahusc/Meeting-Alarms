import SwiftUI

struct TimeZonePickerView: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var selectedTimeZoneID: String
    @State private var searchText = ""

    private var filteredIdentifiers: [String] {
        let all = TimeZone.knownTimeZoneIdentifiers.sorted()

        guard !searchText.isEmpty else { return all }

        return all.filter { id in
            let tz = TimeZone(identifier: id)
            return id.localizedCaseInsensitiveContains(searchText)
                || (tz?.abbreviation() ?? "").localizedCaseInsensitiveContains(searchText)
                || (tz?.localizedName(for: .standard, locale: .current) ?? "")
                    .localizedCaseInsensitiveContains(searchText)
        }
    }

    var body: some View {
        NavigationStack {
            List {
                ForEach(filteredIdentifiers, id: \.self) { (id: String) in
                    timeZoneRow(for: id)
                }
            }
            .searchable(text: $searchText, prompt: "Search time zones")
            .navigationTitle("Time Zone")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }

    @ViewBuilder
    private func timeZoneRow(for id: String) -> some View {
        let tz = TimeZone(identifier: id) ?? .current
        Button {
            selectedTimeZoneID = id
            dismiss()
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(displayName(for: tz))
                        .foregroundStyle(.primary)
                    Text(tz.abbreviation() ?? "")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                Text(offsetString(for: tz))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()

                if selectedTimeZoneID == id {
                    Image(systemName: "checkmark")
                        .foregroundStyle(Color.accentColor)
                }
            }
        }
    }

    private func displayName(for tz: TimeZone) -> String {
        tz.identifier
            .replacingOccurrences(of: "_", with: " ")
            .replacingOccurrences(of: "/", with: " / ")
    }

    private func offsetString(for tz: TimeZone) -> String {
        let seconds = tz.secondsFromGMT()
        let hours = seconds / 3600
        let minutes = abs(seconds / 60) % 60
        return String(format: "UTC%+d:%02d", hours, minutes)
    }
}
