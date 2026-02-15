import SwiftUI

struct FamilyHeartRateView: View {
    @State var viewModel = WatchViewModel()

    var body: some View {
        NavigationStack {
            if !viewModel.isSetUp {
                WatchSetupView(viewModel: viewModel)
            } else {
                heartRateContent
            }
        }
    }

    private var heartRateContent: some View {
        ScrollView {
            VStack(spacing: 12) {
                // Your heart rate
                myHeartRateCard

                if !viewModel.familyHeartRates.isEmpty {
                    Divider()
                    Text("Family")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)

                    ForEach(familyEntries) { entry in
                        familyMemberRow(entry: entry)
                    }
                }
            }
            .padding(.horizontal)
        }
        .navigationTitle("signalX")
        .task {
            await viewModel.startSession()
        }
    }

    private var myHeartRateCard: some View {
        VStack(spacing: 4) {
            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Image(systemName: "heart.fill")
                    .foregroundStyle(heartColor(for: viewModel.heartRateManager.currentHeartRate))
                    .symbolEffect(.pulse, options: .repeating, isActive: viewModel.heartRateManager.currentHeartRate > 0)

                if viewModel.heartRateManager.currentHeartRate > 0 {
                    Text("\(Int(viewModel.heartRateManager.currentHeartRate))")
                        .font(.system(size: 42, weight: .bold, design: .rounded))
                        .contentTransition(.numericText())
                } else {
                    Text("--")
                        .font(.system(size: 42, weight: .bold, design: .rounded))
                        .foregroundStyle(.secondary)
                }

                Text("BPM")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }

            Text(viewModel.displayName)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
    }

    private var familyEntries: [HeartRateEntry] {
        viewModel.familyHeartRates.filter { $0.userID != UserDefaultsManager.shared.memberID }
    }

    private func familyMemberRow(entry: HeartRateEntry) -> some View {
        HStack {
            Image(systemName: "heart.fill")
                .font(.caption)
                .foregroundStyle(heartColor(for: entry.heartRate))

            Text(viewModel.memberName(for: entry.userID))
                .font(.caption)
                .lineLimit(1)

            Spacer()

            Text("\(Int(entry.heartRate))")
                .font(.system(.body, design: .rounded, weight: .semibold))
                .contentTransition(.numericText())

            Text("BPM")
                .font(.system(size: 8))
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, 2)
    }

    private func heartColor(for bpm: Double) -> Color {
        switch HeartRateZone.from(bpm: bpm) {
        case .normal: return .green
        case .elevated: return .yellow
        case .high: return .red
        }
    }
}
