import SwiftUI

struct ContentView: View {
    @ObservedObject var viewModel: DashboardViewModel

    var body: some View {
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
                    Label("Privacy", systemImage: "hand.raised.fill")
                }
        }
        .tint(AppTheme.forest)
    }
}

#Preview {
    ContentView(viewModel: DashboardViewModel())
}
