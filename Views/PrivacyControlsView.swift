import SwiftUI

struct PrivacyControlsView: View {
    @ObservedObject var viewModel: DashboardViewModel

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 18) {
                    summaryCard
                    controlsCard
                }
                .padding(.horizontal, 18)
                .padding(.top, 16)
                .padding(.bottom, 30)
            }
            .background(AppTheme.background.ignoresSafeArea())
            .navigationTitle("Privacy")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    private var summaryCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Sensitive Data Controls")
                .font(.caption.weight(.bold))
                .tracking(1)
                .foregroundStyle(AppTheme.forest.opacity(0.8))

            Text(viewModel.privacySummary)
                .font(.title2.weight(.bold))
                .foregroundStyle(AppTheme.ink)

            Text("This demo keeps controls visible so the user understands which signals help the app make commute recommendations.")
                .font(.subheadline)
                .foregroundStyle(AppTheme.ink.opacity(0.72))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(20)
        .background(cardBackground)
    }

    private var controlsCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Permissions")
                .font(.system(size: 24, weight: .bold, design: .serif))
                .foregroundStyle(AppTheme.ink)

            toggleRow(
                title: "Location",
                subtitle: "Used for route awareness and map context.",
                isOn: Binding(
                    get: { viewModel.locationEnabled },
                    set: { viewModel.locationEnabled = $0 }
                )
            )

            toggleRow(
                title: "Motion Activity",
                subtitle: "Helps the app infer driving, walking, or cycling.",
                isOn: Binding(
                    get: { viewModel.motionEnabled },
                    set: { viewModel.motionEnabled = $0 }
                )
            )

            toggleRow(
                title: "Bluetooth Context",
                subtitle: "Used to detect nearby devices like headphones or car audio.",
                isOn: Binding(
                    get: { viewModel.bluetoothEnabled },
                    set: { viewModel.bluetoothEnabled = $0 }
                )
            )

            toggleRow(
                title: "Health Signals",
                subtitle: "Optional heart-rate context for stress estimation.",
                isOn: Binding(
                    get: { viewModel.healthEnabled },
                    set: { viewModel.healthEnabled = $0 }
                )
            )
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(20)
        .background(cardBackground)
    }

    private func toggleRow(title: String, subtitle: String, isOn: Binding<Bool>) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(.headline)
                        .foregroundStyle(AppTheme.ink)
                    Text(subtitle)
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.ink.opacity(0.7))
                }

                Spacer()

                Toggle("", isOn: isOn)
                    .labelsHidden()
            }
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(Color.white.opacity(0.78))
        )
    }

    private var cardBackground: some View {
        RoundedRectangle(cornerRadius: 30, style: .continuous)
            .fill(Color.white.opacity(0.82))
            .overlay(
                RoundedRectangle(cornerRadius: 30, style: .continuous)
                    .stroke(Color.white.opacity(0.75), lineWidth: 1)
            )
            .shadow(color: .black.opacity(0.04), radius: 14, y: 8)
    }
}
