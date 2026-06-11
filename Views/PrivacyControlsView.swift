import SwiftUI

struct PrivacyControlsView: View {
    @ObservedObject var viewModel: DashboardViewModel

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 18) {
                    backendSyncCard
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

    private var backendSyncCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            Label("Backend Sync", systemImage: "arrow.triangle.2.circlepath")
                .font(.title3.weight(.bold))
                .foregroundStyle(AppTheme.ink)

            Text("Commute information is automatically sent to the local backend dashboard so it can show the latest route, stress, permission, and signal status.")
                .font(.subheadline)
                .foregroundStyle(AppTheme.secondaryText)

            VStack(alignment: .leading, spacing: 8) {
                Text("Information sent")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(AppTheme.secondaryText)

                Text(viewModel.backendSyncPreviewText)
                    .font(.footnote.monospaced())
                    .foregroundStyle(AppTheme.ink)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(12)
                    .background(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(AppTheme.mist)
                    )
            }

            Label(viewModel.uploadStatus, systemImage: "arrow.triangle.2.circlepath")
                .font(.footnote.weight(.medium))
                .foregroundStyle(AppTheme.secondaryText)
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

            Button(role: .destructive) {
                viewModel.deleteAllLocalData()
            } label: {
                Label("Delete commute data", systemImage: "trash")
                    .font(.headline.weight(.semibold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
            }
            .buttonStyle(.bordered)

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
