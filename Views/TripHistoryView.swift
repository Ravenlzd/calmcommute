import SwiftUI

struct TripHistoryView: View {
    @ObservedObject var viewModel: DashboardViewModel

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 18) {
                    overviewCard
                    historyCard
                }
                .padding(.horizontal, 18)
                .padding(.top, 16)
                .padding(.bottom, 30)
            }
            .background(AppTheme.background.ignoresSafeArea())
            .navigationTitle("History")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    private var overviewCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Trip activity")
                .font(.caption.weight(.semibold))
                .foregroundStyle(AppTheme.secondaryText)

            Text("Recent commute sessions saved on this device.")
                .font(.title2.weight(.bold))
                .foregroundStyle(AppTheme.ink)

            Text("Route choices and stress trends from recent trips.")
                .font(.subheadline)
                .foregroundStyle(AppTheme.secondaryText)

            HStack(spacing: 12) {
                insightBox(title: "Trips", value: viewModel.tripCountText)
                insightBox(title: "Avg Stress", value: viewModel.averageStressText)
                insightBox(title: "Minutes", value: viewModel.totalCommuteMinutesText)
            }
            .padding(.top, 8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(20)
        .background(cardBackground)
    }

    private var historyCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("Recent Trips")
                    .font(.title3.weight(.bold))

                Spacer()

                if !viewModel.recentTrips.isEmpty {
                    Button("Clear") {
                        viewModel.clearRecentTrips()
                    }
                    .font(.subheadline.weight(.semibold))
                }
            }
            .foregroundStyle(AppTheme.ink)

            if viewModel.recentTrips.isEmpty {
                Text("Start a commute from the main screen to save trip history here.")
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.ink.opacity(0.65))
                    .padding(.top, 4)
            } else {
                ForEach(viewModel.recentTrips) { trip in
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text(trip.routeName)
                                .font(.headline)
                            Spacer()
                            Text(trip.startedAt.formatted(date: .omitted, time: .shortened))
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(AppTheme.secondaryText)
                        }

                        Text("\(trip.travelMinutes) min - Stress \(trip.stressLevel)/6 - Crowd \(trip.crowdLevel)")
                            .font(.subheadline)
                            .foregroundStyle(AppTheme.secondaryText)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(14)
                    .background(
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .fill(AppTheme.mist)
                    )
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(20)
        .background(cardBackground)
    }

    private var cardBackground: some View {
        RoundedRectangle(cornerRadius: 8, style: .continuous)
            .fill(AppTheme.panel)
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .stroke(AppTheme.line, lineWidth: 1)
            )
    }

    private func insightBox(title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(.caption.weight(.bold))
                .foregroundStyle(AppTheme.secondaryText)
            Text(value)
                .font(.headline)
                .foregroundStyle(AppTheme.ink)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(AppTheme.mist)
        )
    }
}
