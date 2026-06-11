import SwiftUI

struct ContentView: View {
    @ObservedObject var viewModel: DashboardViewModel

    var body: some View {
        VStack(spacing: 0) {
            Text("Commute information is automatically sent to the backend dashboard.")
                .font(.caption)
                .foregroundStyle(AppTheme.secondaryText)
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(AppTheme.panel)

            TabView {
                HomeDashboardView(viewModel: viewModel)
                    .tabItem {
                        Label("Commute", systemImage: "car.fill")
                    }

                TripHistoryView(viewModel: viewModel)
                    .tabItem {
                        Label("History", systemImage: "clock.arrow.circlepath")
                    }

                PrivacyControlsView(viewModel: viewModel)
                    .tabItem {
                        Label("Privacy", systemImage: "lock.shield")
                    }
            }
            .tint(AppTheme.ink)
        }
        .task {
            await viewModel.startAutomaticUpdates()
        }
    }
}

#Preview {
    ContentView(viewModel: DashboardViewModel())
}
