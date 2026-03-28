import Foundation
import CoreLocation
import SwiftUI

struct CommuteLogEntry: Identifiable, Codable {
    let id: UUID
    let routeName: String
    let startedAt: Date
    let travelMinutes: Int
    let stressLevel: Int
    let crowdLevel: String
}

final class DashboardViewModel: ObservableObject {
    @Published var snapshot: CommuteSnapshot
    @Published var recommendation: CommuteRecommendation
    @Published var selectedStressLevel: Int
    @Published var isUsingCalmerRoute: Bool
    @Published var hasStartedCommute: Bool
    @Published var mapStyleSelection: Int
    @Published var recentTrips: [CommuteLogEntry]
    @Published var uploadStatus: String
    @AppStorage("calmcommute.locationEnabled") var locationEnabled = true
    @AppStorage("calmcommute.motionEnabled") var motionEnabled = true
    @AppStorage("calmcommute.bluetoothEnabled") var bluetoothEnabled = true
    @AppStorage("calmcommute.healthEnabled") var healthEnabled = false

    private let engine = CommuteRecommendationEngine()
    private let uploadService = CommuteUploadService()
    private let historyKey = "calmcommute.recentTrips"

    init(snapshot: CommuteSnapshot = PreviewData.sampleSnapshot) {
        self.snapshot = snapshot
        self.selectedStressLevel = min(max(snapshot.stressLevel - 2, 1), 6)
        self.isUsingCalmerRoute = false
        self.hasStartedCommute = false
        self.mapStyleSelection = 0
        self.recentTrips = []
        self.uploadStatus = "Nothing uploaded yet"
        self.recommendation = engine.recommend(for: snapshot)
        loadRecentTrips()
    }

    func refreshDemo() {
        snapshot = PreviewData.rotatingSnapshots.randomElement() ?? snapshot
        selectedStressLevel = min(max(snapshot.stressLevel - 2, 1), 6)
        isUsingCalmerRoute = false
        hasStartedCommute = false
        updateRecommendation()
    }

    func setStressLevel(_ level: Int) {
        selectedStressLevel = level
        hasStartedCommute = false
        updateRecommendation()
    }

    func chooseCalmerRoute() {
        isUsingCalmerRoute = true
        hasStartedCommute = false
        updateRecommendation()
    }

    func useCurrentRoute() {
        isUsingCalmerRoute = false
        hasStartedCommute = false
        updateRecommendation()
    }

    func startCommute() {
        hasStartedCommute = true
        saveTrip()
    }

    func clearRecentTrips() {
        recentTrips = []
        UserDefaults.standard.removeObject(forKey: historyKey)
    }

    func uploadCurrentCommute() async {
        let payload = CommuteUpload(
            routeName: displayedRouteName,
            eta: displayedTravelMinutes,
            stressLevel: displayedStressLevel,
            mode: snapshot.mode.title,
            timestamp: .now
        )

        do {
            _ = try await uploadService.upload(payload)
            await MainActor.run {
                uploadStatus = "Upload successful"
            }
        } catch {
            await MainActor.run {
                uploadStatus = "Upload failed: \(error.localizedDescription)"
            }
        }
    }

    func fetchLatestCommute() async {
        do {
            let latest = try await uploadService.fetchLatest()
            await MainActor.run {
                uploadStatus = "Fetched: \(latest.routeName), ETA \(latest.eta)m"
            }
        } catch {
            await MainActor.run {
                uploadStatus = "Fetch failed: \(error.localizedDescription)"
            }
        }
    }

    var displayedRouteName: String {
        isUsingCalmerRoute ? snapshot.alternateRouteName : snapshot.currentRouteName
    }

    var displayedTravelMinutes: Int {
        isUsingCalmerRoute ? snapshot.alternateTravelMinutes : snapshot.currentTravelMinutes
    }

    var displayedStressLevel: Int {
        selectedStressLevel + 2
    }

    var displayedHeartRate: Int? {
        guard let heartRate = snapshot.heartRate else { return nil }
        let adjustment = (selectedStressLevel - 3) * 3
        return max(72, heartRate + adjustment)
    }

    var crowdLevelText: String {
        if isUsingCalmerRoute {
            return displayedStressLevel >= 7 ? "Moderate" : "Light"
        }

        if displayedStressLevel >= 8 {
            return "Full"
        }

        if displayedStressLevel >= 6 {
            return "Moderate"
        }

        return "Low"
    }

    var statusTitle: String {
        hasStartedCommute ? "Commute in progress" : "Ready for the next commute"
    }

    var statusSummary: String {
        if hasStartedCommute {
            return "Tracking \(displayedRouteName) with an ETA of \(displayedTravelMinutes) minutes."
        }

        if isUsingCalmerRoute {
            return "You switched to the calmer route to lower crowd pressure."
        }

        return recommendation.summary
    }

    var departureRecommendation: String {
        if displayedStressLevel >= 8 && !isUsingCalmerRoute {
            return "Leave \(snapshot.departureDelayMinutes) minutes later for a calmer trip."
        }

        if isUsingCalmerRoute {
            return "The alternate route cuts pressure and saves about \(timeSavedOnCalmerRoute) minutes."
        }

        return "Conditions look steady for your usual departure."
    }

    var timeSavedOnCalmerRoute: Int {
        max(snapshot.currentTravelMinutes - snapshot.alternateTravelMinutes, 0)
    }

    var readinessScore: Int {
        let base = 88 - max(displayedStressLevel - 4, 0) * 7 - (isUsingCalmerRoute ? 0 : 5)
        return max(54, min(base, 96))
    }

    var progressValue: Double {
        hasStartedCommute ? 0.42 : 0.0
    }

    var enabledSignalCount: Int {
        [locationEnabled, motionEnabled, bluetoothEnabled, healthEnabled].filter { $0 }.count
    }

    var privacySummary: String {
        "\(enabledSignalCount) of 4 sensitive signal groups enabled"
    }

    var homeCoordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: 48.2102, longitude: 16.3634)
    }

    var universityCoordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: 48.2132, longitude: 16.3600)
    }

    var currentRouteCoordinates: [CLLocationCoordinate2D] {
        [
            homeCoordinate,
            CLLocationCoordinate2D(latitude: 48.2108, longitude: 16.3667),
            CLLocationCoordinate2D(latitude: 48.2117, longitude: 16.3647),
            universityCoordinate
        ]
    }

    var calmerRouteCoordinates: [CLLocationCoordinate2D] {
        [
            homeCoordinate,
            CLLocationCoordinate2D(latitude: 48.2095, longitude: 16.3610),
            CLLocationCoordinate2D(latitude: 48.2118, longitude: 16.3586),
            universityCoordinate
        ]
    }

    var displayedRouteCoordinates: [CLLocationCoordinate2D] {
        isUsingCalmerRoute ? calmerRouteCoordinates : currentRouteCoordinates
    }

    private func updateRecommendation() {
        recommendation = engine.recommend(for: effectiveSnapshot)
    }

    private func loadRecentTrips() {
        guard let data = UserDefaults.standard.data(forKey: historyKey),
              let trips = try? JSONDecoder().decode([CommuteLogEntry].self, from: data) else {
            return
        }

        recentTrips = trips
    }

    private func saveTrip() {
        let entry = CommuteLogEntry(
            id: UUID(),
            routeName: displayedRouteName,
            startedAt: .now,
            travelMinutes: displayedTravelMinutes,
            stressLevel: displayedStressLevel,
            crowdLevel: crowdLevelText
        )

        recentTrips = [entry] + Array(recentTrips.prefix(4))

        if let data = try? JSONEncoder().encode(recentTrips) {
            UserDefaults.standard.set(data, forKey: historyKey)
        }
    }

    private var effectiveSnapshot: CommuteSnapshot {
        CommuteSnapshot(
            currentRouteName: displayedRouteName,
            alternateRouteName: isUsingCalmerRoute ? snapshot.currentRouteName : snapshot.alternateRouteName,
            currentTravelMinutes: displayedTravelMinutes,
            alternateTravelMinutes: isUsingCalmerRoute ? snapshot.currentTravelMinutes : snapshot.alternateTravelMinutes,
            stressLevel: displayedStressLevel,
            heartRate: displayedHeartRate,
            departureDelayMinutes: snapshot.departureDelayMinutes,
            mode: snapshot.mode,
            hasWatchSignal: snapshot.hasWatchSignal,
            hasHeadphonesSignal: snapshot.hasHeadphonesSignal,
            lastUpdated: snapshot.lastUpdated
        )
    }
}
