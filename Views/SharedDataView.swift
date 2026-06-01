import SwiftUI

struct SharedDataView: View {
    @ObservedObject var viewModel: DashboardViewModel

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 16) {
                    dataCard(
                        title: "Consent Status",
                        rows: [
                            ("Location", viewModel.locationPermissionText),
                            ("Motion Activity", viewModel.motionEnabled ? "Enabled in app" : "Disabled in app"),
                            ("Bluetooth Context", viewModel.bluetoothEnabled ? "Enabled in app" : "Disabled in app"),
                            ("Health Signals", viewModel.healthEnabled ? "Enabled in app" : "Disabled in app")
                        ]
                    )

                    dataCard(
                        title: "Location Shared",
                        rows: [
                            ("Current coordinate", viewModel.currentCoordinateText),
                            ("Destination", viewModel.destinationName),
                            ("Destination coordinate", viewModel.destinationCoordinateText)
                        ]
                    )

                    textCard(title: "Calculated Routes", value: viewModel.routePlanSummaryText)
                    textCard(title: "Local Trip History", value: viewModel.localHistorySummaryText)

                    Button(role: .destructive) {
                        viewModel.deleteAllLocalData()
                    } label: {
                        Label("Delete local commute data", systemImage: "trash")
                            .font(.headline.weight(.semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                    }
                    .buttonStyle(.bordered)
                }
                .padding(.horizontal, 18)
                .padding(.top, 16)
                .padding(.bottom, 30)
            }
            .background(AppTheme.background.ignoresSafeArea())
            .navigationTitle("Shared Data")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    private func dataCard(title: String, rows: [(String, String)]) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            sectionTitle(title)

            ForEach(rows, id: \.0) { row in
                VStack(alignment: .leading, spacing: 4) {
                    Text(row.0)
                        .font(.caption.weight(.bold))
                        .foregroundStyle(AppTheme.forest.opacity(0.8))
                    Text(row.1)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(AppTheme.ink)
                        .textSelection(.enabled)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(12)
                .background(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(Color.white.opacity(0.78))
                )
            }
        }
        .padding(18)
        .background(cardBackground)
    }

    private func textCard(title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionTitle(title)
            Text(value)
                .font(.system(.subheadline, design: .monospaced))
                .foregroundStyle(AppTheme.ink)
                .frame(maxWidth: .infinity, alignment: .leading)
                .textSelection(.enabled)
                .padding(12)
                .background(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(Color.white.opacity(0.78))
                )
        }
        .padding(18)
        .background(cardBackground)
    }

    private func sectionTitle(_ title: String) -> some View {
        Text(title)
            .font(.system(size: 22, weight: .bold, design: .serif))
            .foregroundStyle(AppTheme.ink)
    }

    private var cardBackground: some View {
        RoundedRectangle(cornerRadius: 24, style: .continuous)
            .fill(Color.white.opacity(0.82))
            .overlay(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .stroke(Color.white.opacity(0.75), lineWidth: 1)
            )
            .shadow(color: .black.opacity(0.04), radius: 14, y: 8)
    }
}

#Preview {
    SharedDataView(viewModel: DashboardViewModel())
}
