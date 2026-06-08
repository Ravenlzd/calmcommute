import Foundation
import CoreBluetooth
import CoreLocation
import HealthKit
import MapKit
import SwiftUI

struct CommuteLogEntry: Identifiable, Codable {
    let id: UUID
    let routeName: String
    let startedAt: Date
    let travelMinutes: Int
    let stressLevel: Int
    let crowdLevel: String
}

@MainActor
final class DashboardViewModel: NSObject, ObservableObject, CLLocationManagerDelegate, CBCentralManagerDelegate {
    @Published var snapshot: CommuteSnapshot
    @Published var recommendation: CommuteRecommendation
    @Published var selectedStressLevel: Int
    @Published var isUsingCalmerRoute: Bool
    @Published var hasStartedCommute: Bool
    @Published var mapStyleSelection: Int
    @Published var recentTrips: [CommuteLogEntry]
    @Published var uploadStatus: String
    @Published var commuteStartedAt: Date?
    @Published var destinationQuery: String
    @Published var routeStatus: String
    @Published var currentLocationName: String
    @Published var destinationName: String
    @Published var currentCoordinate: CLLocationCoordinate2D?
    @Published var destinationCoordinate: CLLocationCoordinate2D?
    @Published var routePlans: [RoutePlan]
    @Published var isPlanningRoute: Bool
    @Published var backendURL: String
    @Published var bluetoothStatus: String
    @Published var healthStatus: String
    @Published private var now: Date
    @AppStorage("calmcommute.locationEnabled") var locationEnabled = true
    @AppStorage("calmcommute.motionEnabled") var motionEnabled = true
    @AppStorage("calmcommute.bluetoothEnabled") var bluetoothEnabled = true
    @AppStorage("calmcommute.healthEnabled") var healthEnabled = false

    private let engine = CommuteRecommendationEngine()
    private let uploadService = CommuteUploadService()
    private let locationManager = CLLocationManager()
    private let healthStore = HKHealthStore()
    private let historyKey = "calmcommute.recentTrips"
    private var timer: Timer?
    private var syncTimer: Timer?
    private var autoUploadTask: Task<Void, Never>?
    private var bluetoothManager: CBCentralManager?
    private var didStartAutomaticUpdates = false

    init(snapshot: CommuteSnapshot = PreviewData.sampleSnapshot) {
        self.snapshot = snapshot
        self.selectedStressLevel = min(max(snapshot.stressLevel - 2, 1), 6)
        self.isUsingCalmerRoute = false
        self.hasStartedCommute = false
        self.mapStyleSelection = 0
        self.recentTrips = []
        self.uploadStatus = "No local snapshot saved yet"
        self.commuteStartedAt = nil
        self.destinationQuery = "University of Vienna"
        self.routeStatus = "Use your location and search a destination to calculate real routes."
        self.currentLocationName = "Current location"
        self.destinationName = "University"
        self.currentCoordinate = nil
        self.destinationCoordinate = nil
        self.routePlans = []
        self.isPlanningRoute = false
        self.backendURL = UserDefaults.standard.string(forKey: "calmcommute.backendURL") ?? "http://127.0.0.1:8080"
        self.bluetoothStatus = "Not checked yet"
        self.healthStatus = "Not checked yet"
        self.now = .now
        self.recommendation = engine.recommend(for: snapshot)
        super.init()
        locationManager.delegate = self
        locationManager.desiredAccuracy = kCLLocationAccuracyHundredMeters
        bluetoothManager = CBCentralManager(delegate: self, queue: nil)
        loadRecentTrips()
        startClock()
    }

    deinit {
        timer?.invalidate()
        syncTimer?.invalidate()
        autoUploadTask?.cancel()
    }

    func startAutomaticUpdates() async {
        guard !didStartAutomaticUpdates else { return }
        didStartAutomaticUpdates = true
        uploadStatus = "Looking for laptop dashboard..."

        if locationEnabled {
            requestCurrentLocation()
        }

        requestHealthSignalsIfAvailable()
        queueAutoUpload()

        if routePlans.isEmpty {
            await planRoute()
        }

        syncTimer = Timer.scheduledTimer(withTimeInterval: 20, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.queueAutoUpload()
            }
        }
    }

    func refreshDemo() {
        snapshot = PreviewData.rotatingSnapshots.randomElement() ?? snapshot
        selectedStressLevel = min(max(snapshot.stressLevel - 2, 1), 6)
        isUsingCalmerRoute = false
        hasStartedCommute = false
        commuteStartedAt = nil
        routePlans = []
        currentCoordinate = nil
        destinationCoordinate = nil
        destinationName = "University"
        currentLocationName = "Current location"
        routeStatus = "Demo route loaded. Search a destination to calculate real routes."
        updateRecommendation()
        queueAutoUpload()
    }

    func requestCurrentLocation() {
        switch locationManager.authorizationStatus {
        case .notDetermined:
            routeStatus = "Waiting for location permission..."
            locationManager.requestWhenInUseAuthorization()
        case .authorizedAlways, .authorizedWhenInUse:
            routeStatus = "Updating your current location..."
            locationManager.requestLocation()
        case .denied, .restricted:
            routeStatus = "Location permission is off. Enable it in Settings or plan from the demo start point."
        @unknown default:
            routeStatus = "Unable to read location permission."
        }
    }

    func planRoute() async {
        let trimmedDestination = destinationQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedDestination.isEmpty else {
            routeStatus = "Enter a destination first."
            return
        }

        isPlanningRoute = true
        routeStatus = "Searching for \(trimmedDestination)..."

        do {
            let destination = try await geocode(trimmedDestination)
            destinationCoordinate = destination.placemark.coordinate
            destinationName = destination.name ?? trimmedDestination

            let sourceCoordinate = currentCoordinate ?? homeCoordinate
            let sourceItem = MKMapItem(placemark: MKPlacemark(coordinate: sourceCoordinate))
            let destinationItem = MKMapItem(placemark: MKPlacemark(coordinate: destination.placemark.coordinate))

            let request = MKDirections.Request()
            request.source = sourceItem
            request.destination = destinationItem
            request.requestsAlternateRoutes = true
            request.transportType = transportType

            let response = try await MKDirections(request: request).calculate()
            let plans = response.routes
                .prefix(3)
                .enumerated()
                .map { index, route in
                    RoutePlan(
                        name: route.name.isEmpty ? "Route \(index + 1)" : route.name,
                        travelMinutes: max(Int(route.expectedTravelTime / 60), 1),
                        distanceMeters: route.distance,
                        expectedTrafficDelayMinutes: trafficDelayMinutes(for: route),
                        coordinates: route.polyline.coordinates
                    )
                }

            guard let firstPlan = plans.first else {
                routeStatus = "No route found for that destination."
                isPlanningRoute = false
                return
            }

            routePlans = Array(plans)
            isUsingCalmerRoute = plans.count > 1 && recommendedRouteIndex == 1
            applyRoutePlans(primary: firstPlan, alternate: plans.dropFirst().first)
            routeStatus = "Found \(plans.count) route\(plans.count == 1 ? "" : "s") to \(destinationName)."
            queueAutoUpload()
        } catch {
            routeStatus = "Route search failed: \(error.localizedDescription)"
        }

        isPlanningRoute = false
    }

    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        Task { @MainActor in
            if manager.authorizationStatus == .authorizedAlways || manager.authorizationStatus == .authorizedWhenInUse {
                manager.requestLocation()
            }
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else { return }
        Task { @MainActor in
            currentCoordinate = location.coordinate
            currentLocationName = "Your location"
            routeStatus = "Current location ready. Search a destination to calculate routes."
            queueAutoUpload()
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        Task { @MainActor in
            routeStatus = "Location update failed: \(error.localizedDescription)"
        }
    }

    func setStressLevel(_ level: Int) {
        selectedStressLevel = level
        hasStartedCommute = false
        commuteStartedAt = nil
        updateRecommendation()
        queueAutoUpload()
    }

    func chooseCalmerRoute() {
        guard routePlans.isEmpty || routePlans.count > 1 else {
            routeStatus = "Only one route was found for this destination."
            return
        }
        isUsingCalmerRoute = true
        hasStartedCommute = false
        commuteStartedAt = nil
        updateRecommendation()
        routeStatus = "Calmer route selected."
        queueAutoUpload()
    }

    func useCurrentRoute() {
        isUsingCalmerRoute = false
        hasStartedCommute = false
        commuteStartedAt = nil
        updateRecommendation()
        routeStatus = "Current route selected."
        queueAutoUpload()
    }

    func setMode(_ mode: CommuteMode) {
        snapshot = CommuteSnapshot(
            currentRouteName: snapshot.currentRouteName,
            alternateRouteName: snapshot.alternateRouteName,
            currentTravelMinutes: snapshot.currentTravelMinutes,
            alternateTravelMinutes: snapshot.alternateTravelMinutes,
            stressLevel: snapshot.stressLevel,
            heartRate: snapshot.heartRate,
            departureDelayMinutes: snapshot.departureDelayMinutes,
            mode: mode,
            hasWatchSignal: snapshot.hasWatchSignal,
            hasHeadphonesSignal: snapshot.hasHeadphonesSignal,
            lastUpdated: .now
        )
        routePlans = []
        updateRecommendation()
        queueAutoUpload()
    }

    func startCommute() {
        guard !hasStartedCommute else { return }
        hasStartedCommute = true
        commuteStartedAt = .now
        uploadStatus = "Starting trip and syncing to laptop..."
        Task {
            if routePlans.isEmpty {
                await planRoute()
            }
            await uploadCurrentCommute()
        }
    }

    func finishCommute() {
        guard hasStartedCommute else { return }
        saveTrip()
        hasStartedCommute = false
        commuteStartedAt = nil
        uploadStatus = "Trip saved to history"
        queueAutoUpload()
    }

    func cancelCommute() {
        hasStartedCommute = false
        commuteStartedAt = nil
        uploadStatus = "Trip cancelled"
    }

    func clearRecentTrips() {
        recentTrips = []
        UserDefaults.standard.removeObject(forKey: historyKey)
    }

    func deleteAllLocalData() {
        clearRecentTrips()
        uploadService.deleteLatest()
        uploadStatus = "Local commute data deleted"

        Task {
            do {
                let result = try await uploadService.deleteRemoteUploads()
                await MainActor.run {
                    uploadStatus = "Local data deleted. \(result)"
                }
            } catch {
                await MainActor.run {
                    uploadStatus = "Local data deleted. Laptop dashboard not cleared: \(error.localizedDescription)"
                }
            }
        }
    }

    func saveBackendURL() {
        uploadService.backendURLString = backendURL
        uploadStatus = "Backend set to \(backendURL)"
    }

    func uploadCurrentCommute() async {
        let payload = CommuteUpload(
            routeName: displayedRouteName,
            destinationName: destinationName,
            eta: displayedTravelMinutes,
            distanceText: routeDistanceText,
            stressLevel: displayedStressLevel,
            crowdLevel: crowdLevelText,
            mode: snapshot.mode.title,
            heartRate: displayedHeartRate,
            bluetoothStatus: bluetoothStatus,
            healthStatus: healthStatus,
            locationPermission: locationPermissionText,
            currentLatitude: currentCoordinate?.latitude,
            currentLongitude: currentCoordinate?.longitude,
            destinationLatitude: destinationCoordinate?.latitude,
            destinationLongitude: destinationCoordinate?.longitude,
            enabledSignals: enabledSignalNames,
            timestamp: .now
        )

        do {
            let result = try await uploadService.upload(payload)
            await MainActor.run {
                uploadStatus = result
            }
        } catch {
            await MainActor.run {
                uploadStatus = "Save failed: \(error.localizedDescription)"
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
                uploadStatus = "No saved snapshot yet"
            }
        }
    }

    nonisolated func centralManagerDidUpdateState(_ central: CBCentralManager) {
        Task { @MainActor in
            switch central.state {
            case .poweredOn:
                bluetoothStatus = bluetoothEnabled ? "Bluetooth available" : "Disabled in app"
            case .poweredOff:
                bluetoothStatus = "Bluetooth is off"
            case .unauthorized:
                bluetoothStatus = "Bluetooth permission denied"
            case .unsupported:
                bluetoothStatus = "Bluetooth unsupported"
            case .resetting:
                bluetoothStatus = "Bluetooth resetting"
            case .unknown:
                bluetoothStatus = "Bluetooth state unknown"
            @unknown default:
                bluetoothStatus = "Bluetooth state unavailable"
            }
            queueAutoUpload()
        }
    }

    var displayedRouteName: String {
        if let plan = routePlans[safe: selectedRouteIndex] {
            return plan.name
        }

        return isUsingCalmerRoute ? snapshot.alternateRouteName : snapshot.currentRouteName
    }

    var displayedTravelMinutes: Int {
        if let plan = routePlans[safe: selectedRouteIndex] {
            return plan.travelMinutes
        }

        return isUsingCalmerRoute ? snapshot.alternateTravelMinutes : snapshot.currentTravelMinutes
    }

    var appleMapsDirectionsURL: URL? {
        var components = URLComponents(string: "http://maps.apple.com/")
        var queryItems = [
            URLQueryItem(name: "daddr", value: mapsDestinationText),
            URLQueryItem(name: "dirflg", value: appleMapsDirectionFlag)
        ]

        if let currentCoordinate {
            queryItems.append(URLQueryItem(name: "saddr", value: coordinateText(currentCoordinate)))
        }

        components?.queryItems = queryItems
        return components?.url
    }

    var displayedStressLevel: Int {
        selectedStressLevel
    }

    var displayedHeartRate: Int? {
        guard let heartRate = snapshot.heartRate else { return nil }
        let adjustment = (selectedStressLevel - 3) * 3
        return max(72, heartRate + adjustment)
    }

    var crowdLevelText: String {
        if isUsingCalmerRoute {
            return displayedStressLevel >= 5 ? "Moderate" : "Light"
        }

        if displayedStressLevel >= 5 {
            return "Full"
        }

        if displayedStressLevel >= 3 {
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
        if displayedStressLevel >= 5 && !isUsingCalmerRoute {
            return "Leave \(snapshot.departureDelayMinutes) minutes later for a calmer trip."
        }

        if isUsingCalmerRoute {
            return "The alternate route cuts pressure and saves about \(timeSavedOnCalmerRoute) minutes."
        }

        return "Conditions look steady for your usual departure."
    }

    var timeSavedOnCalmerRoute: Int {
        if routePlans.count > 1 {
            return max(routePlans[0].travelMinutes - routePlans[recommendedRouteIndex].travelMinutes, 0)
        }

        return max(snapshot.currentTravelMinutes - snapshot.alternateTravelMinutes, 0)
    }

    var readinessScore: Int {
        let base = 88 - max(displayedStressLevel - 3, 0) * 8 - (isUsingCalmerRoute ? 0 : 5)
        return max(54, min(base, 96))
    }

    var progressValue: Double {
        guard hasStartedCommute, let commuteStartedAt else { return 0.0 }
        let elapsedMinutes = now.timeIntervalSince(commuteStartedAt) / 60
        return min(max(elapsedMinutes / Double(max(displayedTravelMinutes, 1)), 0), 0.97)
    }

    var tripElapsedText: String {
        guard hasStartedCommute, let commuteStartedAt else { return "0 min" }
        let seconds = Int(now.timeIntervalSince(commuteStartedAt))
        if seconds < 60 {
            return "\(seconds)s"
        }

        return "\(seconds / 60) min"
    }

    var enabledSignalCount: Int {
        [locationEnabled, motionEnabled, bluetoothEnabled, healthEnabled].filter { $0 }.count
    }

    var privacySummary: String {
        "\(enabledSignalCount) of 4 sensitive signal groups enabled"
    }

    var enabledSignalNames: [String] {
        [
            locationEnabled ? "Location" : nil,
            motionEnabled ? "Motion Activity" : nil,
            bluetoothEnabled ? "Bluetooth Context" : nil,
            healthEnabled ? "Health Signals" : nil
        ].compactMap { $0 }
    }

    var locationPermissionText: String {
        switch locationManager.authorizationStatus {
        case .notDetermined:
            return "Not requested"
        case .restricted:
            return "Restricted"
        case .denied:
            return "Denied"
        case .authorizedAlways:
            return "Always allowed"
        case .authorizedWhenInUse:
            return "Allowed while using app"
        @unknown default:
            return "Unknown"
        }
    }

    var currentCoordinateText: String {
        guard let currentCoordinate else { return "No live location received yet" }
        return coordinateText(currentCoordinate)
    }

    var destinationCoordinateText: String {
        guard let destinationCoordinate else { return "No destination searched yet" }
        return coordinateText(destinationCoordinate)
    }

    var routePlanSummaryText: String {
        guard !routePlans.isEmpty else { return "No real route calculated yet" }
        return routePlans
            .enumerated()
            .map { index, plan in
                let distance = String(format: "%.1f km", plan.distanceMeters / 1000)
                return "\(index + 1). \(plan.name) - \(plan.travelMinutes) min, \(distance)"
            }
            .joined(separator: "\n")
    }

    var localHistorySummaryText: String {
        guard !recentTrips.isEmpty else { return "No saved trip history yet" }
        return recentTrips
            .map { "\($0.routeName) - \($0.travelMinutes) min, stress \($0.stressLevel)/6" }
            .joined(separator: "\n")
    }

    var tripCountText: String {
        "\(recentTrips.count)"
    }

    var averageStressText: String {
        guard !recentTrips.isEmpty else { return "-" }
        let total = recentTrips.reduce(0) { $0 + $1.stressLevel }
        return String(format: "%.1f", Double(total) / Double(recentTrips.count))
    }

    var totalCommuteMinutesText: String {
        let total = recentTrips.reduce(0) { $0 + $1.travelMinutes }
        return "\(total)"
    }

    var homeCoordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: 48.2102, longitude: 16.3634)
    }

    var universityCoordinate: CLLocationCoordinate2D {
        destinationCoordinate ?? CLLocationCoordinate2D(latitude: 48.2132, longitude: 16.3600)
    }

    var currentRouteCoordinates: [CLLocationCoordinate2D] {
        if let plan = routePlans.first {
            return plan.coordinates
        }

        return [
            currentCoordinate ?? homeCoordinate,
            CLLocationCoordinate2D(latitude: 48.2108, longitude: 16.3667),
            CLLocationCoordinate2D(latitude: 48.2117, longitude: 16.3647),
            universityCoordinate
        ]
    }

    var calmerRouteCoordinates: [CLLocationCoordinate2D] {
        if let plan = routePlans[safe: recommendedRouteIndex] {
            return plan.coordinates
        }

        return [
            currentCoordinate ?? homeCoordinate,
            CLLocationCoordinate2D(latitude: 48.2095, longitude: 16.3610),
            CLLocationCoordinate2D(latitude: 48.2118, longitude: 16.3586),
            universityCoordinate
        ]
    }

    var displayedRouteCoordinates: [CLLocationCoordinate2D] {
        isUsingCalmerRoute ? calmerRouteCoordinates : currentRouteCoordinates
    }

    var hasRealRoute: Bool {
        !routePlans.isEmpty
    }

    var routeDistanceText: String {
        guard let meters = routePlans[safe: selectedRouteIndex]?.distanceMeters else { return "Demo" }
        let kilometers = meters / 1000
        return String(format: "%.1f km", kilometers)
    }

    var sourceCoordinate: CLLocationCoordinate2D {
        currentCoordinate ?? homeCoordinate
    }

    private var selectedRouteIndex: Int {
        isUsingCalmerRoute ? recommendedRouteIndex : 0
    }

    private var recommendedRouteIndex: Int {
        guard routePlans.count > 1 else { return 0 }
        let scored = routePlans.enumerated().dropFirst().map { index, plan in
            let crowdPenalty = plan.expectedTrafficDelayMinutes * 2
            let timePenalty = plan.travelMinutes
            return (index, score: timePenalty + crowdPenalty)
        }

        return scored.min { $0.score < $1.score }?.0 ?? 0
    }

    private var transportType: MKDirectionsTransportType {
        switch snapshot.mode {
        case .walking:
            return .walking
        case .driving:
            return .automobile
        case .cycling:
            return .any
        case .stationary:
            return .transit
        }
    }

    private var appleMapsDirectionFlag: String {
        switch snapshot.mode {
        case .walking:
            return "w"
        case .stationary:
            return "r"
        case .driving, .cycling:
            return "d"
        }
    }

    private var mapsDestinationText: String {
        if let destinationCoordinate {
            return coordinateText(destinationCoordinate)
        }

        let trimmedDestination = destinationQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmedDestination.isEmpty ? coordinateText(universityCoordinate) : trimmedDestination
    }

    private func updateRecommendation() {
        recommendation = engine.recommend(for: effectiveSnapshot)
    }

    private func geocode(_ query: String) async throws -> MKMapItem {
        let request = MKLocalSearch.Request()
        request.naturalLanguageQuery = query
        request.region = MKCoordinateRegion(
            center: sourceCoordinate,
            span: MKCoordinateSpan(latitudeDelta: 0.35, longitudeDelta: 0.35)
        )

        let response = try await MKLocalSearch(request: request).start()
        if let item = response.mapItems.first {
            return item
        }

        throw CLError(.geocodeFoundNoResult)
    }

    private func applyRoutePlans(primary: RoutePlan, alternate: RoutePlan?) {
        let alternatePlan = alternate ?? primary
        snapshot = CommuteSnapshot(
            currentRouteName: primary.name,
            alternateRouteName: alternatePlan.name,
            currentTravelMinutes: primary.travelMinutes,
            alternateTravelMinutes: alternatePlan.travelMinutes,
            stressLevel: displayedStressLevel,
            heartRate: displayedHeartRate,
            departureDelayMinutes: max(alternatePlan.expectedTrafficDelayMinutes, 5),
            mode: snapshot.mode,
            hasWatchSignal: snapshot.hasWatchSignal,
            hasHeadphonesSignal: snapshot.hasHeadphonesSignal,
            lastUpdated: .now
        )
        updateRecommendation()
    }

    private func trafficDelayMinutes(for route: MKRoute) -> Int {
        guard route.expectedTravelTime > 0 else { return 0 }
        let directDistance = CLLocation(latitude: sourceCoordinate.latitude, longitude: sourceCoordinate.longitude)
            .distance(from: CLLocation(latitude: universityCoordinate.latitude, longitude: universityCoordinate.longitude))
        let detourRatio = route.distance / max(directDistance, 1)
        return max(Int((detourRatio - 1.15) * 12), 0)
    }

    private func coordinateText(_ coordinate: CLLocationCoordinate2D) -> String {
        String(format: "%.5f, %.5f", coordinate.latitude, coordinate.longitude)
    }

    private func startClock() {
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.now = .now
            }
        }
    }

    private func queueAutoUpload() {
        autoUploadTask?.cancel()
        autoUploadTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(1.2))
            guard !Task.isCancelled, let self else { return }
            await self.uploadCurrentCommute()
        }
    }

    private func requestHealthSignalsIfAvailable() {
        guard healthEnabled else {
            healthStatus = "Disabled in app"
            return
        }

        guard HKHealthStore.isHealthDataAvailable(),
              let heartRateType = HKObjectType.quantityType(forIdentifier: .heartRate) else {
            healthStatus = "Health data unavailable"
            return
        }

        Task {
            do {
                try await healthStore.requestAuthorization(toShare: [], read: [heartRateType])
                await fetchLatestHeartRate(heartRateType)
            } catch {
                healthStatus = "Health permission unavailable"
            }
        }
    }

    private func fetchLatestHeartRate(_ heartRateType: HKQuantityType) async {
        await withCheckedContinuation { continuation in
            let sort = NSSortDescriptor(key: HKSampleSortIdentifierStartDate, ascending: false)
            let query = HKSampleQuery(sampleType: heartRateType, predicate: nil, limit: 1, sortDescriptors: [sort]) { [weak self] _, samples, error in
                Task { @MainActor in
                    if let sample = samples?.first as? HKQuantitySample {
                        let unit = HKUnit.count().unitDivided(by: .minute())
                        let bpm = Int(sample.quantity.doubleValue(for: unit).rounded())
                        self?.snapshot = CommuteSnapshot(
                            currentRouteName: self?.snapshot.currentRouteName ?? "",
                            alternateRouteName: self?.snapshot.alternateRouteName ?? "",
                            currentTravelMinutes: self?.snapshot.currentTravelMinutes ?? 0,
                            alternateTravelMinutes: self?.snapshot.alternateTravelMinutes ?? 0,
                            stressLevel: self?.snapshot.stressLevel ?? 5,
                            heartRate: bpm,
                            departureDelayMinutes: self?.snapshot.departureDelayMinutes ?? 0,
                            mode: self?.snapshot.mode ?? .driving,
                            hasWatchSignal: true,
                            hasHeadphonesSignal: self?.snapshot.hasHeadphonesSignal ?? false,
                            lastUpdated: .now
                        )
                        self?.healthStatus = "Heart rate fetched"
                    } else {
                        self?.healthStatus = error == nil ? "No heart-rate sample found" : "Health read failed"
                    }
                    self?.queueAutoUpload()
                    continuation.resume()
                }
            }
            healthStore.execute(query)
        }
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

private extension MKPolyline {
    var coordinates: [CLLocationCoordinate2D] {
        var coordinates = Array(repeating: CLLocationCoordinate2D(), count: pointCount)
        getCoordinates(&coordinates, range: NSRange(location: 0, length: pointCount))
        return coordinates
    }
}

private extension Array {
    subscript(safe index: Int) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}
