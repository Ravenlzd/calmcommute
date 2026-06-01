import SwiftUI
import MapKit

struct HomeDashboardView: View {
    @ObservedObject var viewModel: DashboardViewModel
    @Environment(\.openURL) private var openURL
    @State private var mapPosition: MapCameraPosition = .automatic
    @FocusState private var destinationFieldFocused: Bool

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 18) {
                    heroCard
                    summaryCard
                    stressCheckCard
                    mapCard
                    actionsCard
                    companionCard
                }
                .padding(.horizontal, 18)
                .padding(.top, 16)
                .padding(.bottom, 30)
            }
            .background(backgroundLayer.ignoresSafeArea())
            .navigationTitle("CalmCommute")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Demo") {
                        viewModel.refreshDemo()
                        focusMap()
                    }
                    .font(.subheadline.weight(.semibold))
                }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") {
                        destinationFieldFocused = false
                    }
                    .font(.headline.weight(.semibold))
                }
            }
        }
        .task {
            await viewModel.startAutomaticUpdates()
            focusMap()
        }
        .onChange(of: viewModel.displayedRouteName) { _, _ in
            focusMap()
        }
    }

    private var backgroundLayer: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(red: 0.96, green: 0.95, blue: 0.90),
                    Color(red: 0.92, green: 0.95, blue: 0.97)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            Circle()
                .fill(AppTheme.sand.opacity(0.35))
                .frame(width: 220, height: 220)
                .offset(x: 130, y: -270)

            Circle()
                .fill(AppTheme.mist.opacity(0.6))
                .frame(width: 260, height: 260)
                .offset(x: -150, y: 320)
        }
    }

    private var heroCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(viewModel.statusTitle)
                .font(.caption.weight(.bold))
                .tracking(1.1)
                .foregroundStyle(AppTheme.forest.opacity(0.8))

            Text(viewModel.hasStartedCommute ? "You’re on your way." : "Plan a calmer trip.")
                .font(.system(size: 30, weight: .bold, design: .rounded))
                .foregroundStyle(AppTheme.ink)

            Text(viewModel.statusSummary)
                .font(.subheadline)
                .foregroundStyle(AppTheme.ink.opacity(0.72))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(22)
        .background(cardShell)
    }

    private var summaryCard: some View {
        card {
            VStack(alignment: .leading, spacing: 16) {
                sectionTitle("Next Commute")

                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 10) {
                        TextField("Search destination", text: $viewModel.destinationQuery)
                            .textInputAutocapitalization(.words)
                            .submitLabel(.route)
                            .foregroundStyle(AppTheme.ink)
                            .tint(AppTheme.forest)
                            .focused($destinationFieldFocused)
                            .padding(.horizontal, 14)
                            .frame(height: 46)
                            .background(
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .fill(Color.white.opacity(0.82))
                            )
                            .onSubmit {
                                Task {
                                    await viewModel.planRoute()
                                    focusMap()
                                }
                            }

                        Button {
                            viewModel.requestCurrentLocation()
                        } label: {
                            Image(systemName: "location.fill")
                                .font(.headline)
                                .foregroundStyle(.white)
                                .frame(width: 46, height: 46)
                                .background(
                                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                                        .fill(AppTheme.forest)
                                )
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Use current location")
                    }

                    Button {
                        Task {
                            await viewModel.planRoute()
                            focusMap()
                        }
                    } label: {
                        HStack {
                            if viewModel.isPlanningRoute {
                                ProgressView()
                                    .tint(.white)
                            } else {
                                Image(systemName: "point.topleft.down.curvedto.point.bottomright.up")
                            }
                            Text(viewModel.isPlanningRoute ? "Planning route" : "Calculate route")
                        }
                        .font(.headline.weight(.semibold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 13)
                        .background(
                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                                .fill(AppTheme.clay)
                        )
                    }
                    .buttonStyle(.plain)
                    .disabled(viewModel.isPlanningRoute)

                    Text(viewModel.routeStatus)
                        .font(.footnote)
                        .foregroundStyle(AppTheme.ink.opacity(0.68))
                }

                VStack(spacing: 0) {
                    HStack {
                        routeText("From", viewModel.currentLocationName)
                        Spacer()
                        Image(systemName: "arrow.right")
                            .foregroundStyle(AppTheme.forest)
                        Spacer()
                        routeText("To", viewModel.destinationName)
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 14)

                    divider

                    HStack(spacing: 0) {
                        metricBox(title: "ETA", value: "\(viewModel.displayedTravelMinutes) min")
                        verticalDivider
                        modePicker
                    }

                    divider

                    infoLine("Route", value: viewModel.displayedRouteName)
                    divider
                    infoLine("Distance", value: viewModel.routeDistanceText)
                    divider
                    infoLine("Crowd level", value: viewModel.crowdLevelText)
                    divider
                    infoLine("Stress", value: stressLabel)
                }
                .background(infoPanel)

                HStack(spacing: 12) {
                    statChip(title: "Readiness", value: "\(viewModel.readinessScore)%")
                    statChip(title: "Heart Rate", value: heartRateLabel)
                    statChip(title: "Signals", value: "\(viewModel.enabledSignalCount)")
                }
            }
        }
    }

    private var stressCheckCard: some View {
        card {
            VStack(alignment: .leading, spacing: 16) {
                sectionTitle("Stress Check")

                Text("How stressed are you right now?")
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.ink.opacity(0.72))

                HStack(spacing: 10) {
                    ForEach(1...6, id: \.self) { level in
                        Button {
                            viewModel.setStressLevel(level)
                        } label: {
                            Text("\(level)")
                                .font(.headline.weight(.semibold))
                                .frame(maxWidth: .infinity)
                                .frame(height: 42)
                                .background(
                                    Circle()
                                        .fill(level == viewModel.selectedStressLevel ? AppTheme.forest : Color.black.opacity(0.06))
                                )
                                .foregroundStyle(level == viewModel.selectedStressLevel ? .white : AppTheme.ink)
                        }
                        .buttonStyle(.plain)
                    }
                }

                Text(viewModel.departureRecommendation)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(AppTheme.forest)
                    .padding(.top, 4)
            }
        }
    }

    private var mapCard: some View {
        card {
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    sectionTitle("Live Map")
                    Spacer()
                    Picker("Map style", selection: $viewModel.mapStyleSelection) {
                        Text("Clean").tag(0)
                        Text("Hybrid").tag(1)
                    }
                    .pickerStyle(.segmented)
                    .frame(width: 160)
                }

                Map(position: $mapPosition, interactionModes: .all) {
                    Annotation(viewModel.currentLocationName, coordinate: viewModel.sourceCoordinate) {
                        markerBubble(symbol: "house.fill", tint: AppTheme.clay)
                    }

                    Annotation(viewModel.destinationName, coordinate: viewModel.universityCoordinate) {
                        markerBubble(symbol: "flag.fill", tint: AppTheme.forest)
                    }

                    MapPolyline(coordinates: viewModel.displayedRouteCoordinates)
                        .stroke(viewModel.isUsingCalmerRoute ? AppTheme.forest : AppTheme.ink, style: StrokeStyle(lineWidth: 6, lineCap: .round, lineJoin: .round))
                }
                .mapStyle(viewModel.mapStyleSelection == 0 ? .standard(elevation: .realistic) : .hybrid)
                .frame(height: 250)
                .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 28, style: .continuous)
                        .stroke(AppTheme.line, lineWidth: 1.2)
                )

                HStack(spacing: 12) {
                    routePill(title: "Current", active: !viewModel.isUsingCalmerRoute) {
                        viewModel.useCurrentRoute()
                        focusMap()
                    }
                    routePill(title: "Calmer", active: viewModel.isUsingCalmerRoute) {
                        viewModel.chooseCalmerRoute()
                        focusMap()
                    }
                }
            }
        }
    }

    private var actionsCard: some View {
        card {
            VStack(alignment: .leading, spacing: 14) {
                sectionTitle("Recommendations")

                Text(viewModel.recommendation.title)
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(AppTheme.ink)

                Text(viewModel.recommendation.summary)
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.ink.opacity(0.72))

                HStack(spacing: 12) {
                    if viewModel.hasStartedCommute {
                        Button {
                            viewModel.finishCommute()
                        } label: {
                            actionButtonLabel("Finish trip", tint: AppTheme.forest, filled: true)
                        }
                        .buttonStyle(.plain)

                        Button {
                            viewModel.cancelCommute()
                        } label: {
                            actionButtonLabel("Cancel", tint: AppTheme.clay, filled: false)
                        }
                        .buttonStyle(.plain)
                    } else {
                        Button {
                            viewModel.chooseCalmerRoute()
                            focusMap()
                        } label: {
                            actionButtonLabel("Calmer route", tint: AppTheme.forest, filled: viewModel.isUsingCalmerRoute)
                        }
                        .buttonStyle(.plain)

                        Button {
                            viewModel.startCommute()
                            if let directionsURL = viewModel.appleMapsDirectionsURL {
                                openURL(directionsURL)
                            }
                        } label: {
                            actionButtonLabel("Start trip", tint: AppTheme.clay, filled: true)
                        }
                        .buttonStyle(.plain)
                    }
                }

                if viewModel.hasStartedCommute {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("Trip progress")
                            Spacer()
                            Text(viewModel.tripElapsedText)
                                .fontWeight(.semibold)
                        }
                        .font(.subheadline)
                        ProgressView(value: viewModel.progressValue)
                            .tint(AppTheme.forest)
                    }
                    .padding(.top, 4)
                }

                divider
                    .padding(.vertical, 4)

                Text("Laptop Sync")
                    .font(.headline)
                    .foregroundStyle(AppTheme.ink)

                Text(viewModel.uploadStatus)
                    .font(.footnote)
                    .foregroundStyle(AppTheme.ink.opacity(0.7))
            }
        }
    }

    private var companionCard: some View {
        card {
            HStack(alignment: .top, spacing: 16) {
                watchMock

                VStack(alignment: .leading, spacing: 10) {
                    sectionTitle("Watch Companion")

                    Text("A quick-glance version mirrors the same route, ETA, crowd level, and stress trend for the commute.")
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.ink.opacity(0.72))

                    Label(viewModel.displayedRouteName, systemImage: "location")
                    Label("\(viewModel.displayedTravelMinutes) min ETA", systemImage: "clock")
                    Label("Crowd: \(viewModel.crowdLevelText)", systemImage: "person.3")
                    Label(viewModel.hasStartedCommute ? "Live trip running" : "Ready to start", systemImage: "applewatch")
                }
                .font(.subheadline.weight(.medium))
                .foregroundStyle(AppTheme.ink)
            }
        }
    }

    private var watchMock: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 38, style: .continuous)
                .fill(Color(red: 0.83, green: 0.87, blue: 0.89))
                .frame(width: 112, height: 220)

            RoundedRectangle(cornerRadius: 30, style: .continuous)
                .fill(Color(red: 0.63, green: 0.67, blue: 0.71))
                .frame(width: 126, height: 150)

            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(Color.white)
                .frame(width: 104, height: 128)
                .overlay(
                    VStack(spacing: 0) {
                        watchText("To Uni", size: 13, weight: .medium)
                        divider.frame(width: 80)
                        watchText("\(viewModel.displayedTravelMinutes) min", size: 18, weight: .bold)
                        divider.frame(width: 80)
                        watchText("Crowd: \(viewModel.crowdLevelText.uppercased())", size: 9, weight: .regular)
                        divider.frame(width: 80)
                        watchText("Stress: \(stressArrow)", size: 9, weight: .regular)
                        divider.frame(width: 80)
                        Text(viewModel.hasStartedCommute ? "Live" : "Start")
                            .font(.system(size: 11, weight: .semibold))
                            .padding(.horizontal, 14)
                            .padding(.vertical, 5)
                            .background(
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .stroke(AppTheme.ink, lineWidth: 1.2)
                            )
                            .padding(.top, 7)
                    }
                    .padding(.vertical, 8)
                )
        }
        .frame(width: 126, height: 220)
    }

    private var cardShell: some View {
        RoundedRectangle(cornerRadius: 30, style: .continuous)
            .fill(Color.white.opacity(0.78))
            .overlay(
                RoundedRectangle(cornerRadius: 30, style: .continuous)
                    .stroke(Color.white.opacity(0.7), lineWidth: 1)
            )
            .shadow(color: .black.opacity(0.05), radius: 18, y: 10)
    }

    private var infoPanel: some View {
        RoundedRectangle(cornerRadius: 26, style: .continuous)
            .fill(Color.white.opacity(0.78))
            .overlay(
                RoundedRectangle(cornerRadius: 26, style: .continuous)
                    .stroke(AppTheme.line, lineWidth: 1.4)
            )
    }

    private func card<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        content()
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(20)
            .background(
                RoundedRectangle(cornerRadius: 30, style: .continuous)
                    .fill(Color(red: 0.89, green: 0.94, blue: 0.95).opacity(0.88))
                    .overlay(
                        RoundedRectangle(cornerRadius: 30, style: .continuous)
                            .stroke(Color.white.opacity(0.7), lineWidth: 1)
                    )
            )
            .shadow(color: .black.opacity(0.05), radius: 16, y: 8)
    }

    private func sectionTitle(_ title: String) -> some View {
        Text(title)
            .font(.system(size: 24, weight: .bold, design: .serif))
            .foregroundStyle(AppTheme.ink)
    }

    private func routeText(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.caption.weight(.bold))
                .foregroundStyle(AppTheme.forest.opacity(0.8))
            Text(value)
                .font(.headline.weight(.semibold))
                .foregroundStyle(AppTheme.ink)
        }
    }

    private func metricBox(title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption.weight(.bold))
                .foregroundStyle(AppTheme.forest.opacity(0.8))
            Text(value)
                .font(.title3.weight(.semibold))
                .foregroundStyle(AppTheme.ink)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
    }

    private func infoLine(_ title: String, value: String) -> some View {
        HStack {
            Text(title)
                .foregroundStyle(AppTheme.ink.opacity(0.72))
            Spacer()
            Text(value)
                .fontWeight(.semibold)
                .foregroundStyle(AppTheme.ink)
        }
        .font(.subheadline)
        .padding(.horizontal, 16)
        .padding(.vertical, 13)
    }

    private func statChip(title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(.caption.weight(.bold))
                .foregroundStyle(AppTheme.forest.opacity(0.78))
            Text(value)
                .font(.headline)
                .foregroundStyle(AppTheme.ink)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Color.white.opacity(0.75))
        )
    }

    private func markerBubble(symbol: String, tint: Color) -> some View {
        Image(systemName: symbol)
            .font(.system(size: 14, weight: .bold))
            .foregroundStyle(.white)
            .frame(width: 30, height: 30)
            .background(Circle().fill(tint))
            .shadow(color: .black.opacity(0.15), radius: 4, y: 2)
    }

    private func routePill(title: String, active: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(active ? .white : AppTheme.ink)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(active ? AppTheme.forest : Color.white.opacity(0.72))
                )
        }
        .buttonStyle(.plain)
    }

    private func actionButtonLabel(_ title: String, tint: Color, filled: Bool) -> some View {
        Text(title)
            .font(.headline.weight(.semibold))
            .foregroundStyle(filled ? .white : tint)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(filled ? tint : Color.white.opacity(0.78))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(tint, lineWidth: filled ? 0 : 1.4)
            )
    }

    private func watchText(_ value: String, size: CGFloat, weight: Font.Weight) -> some View {
        HStack {
            Text(value)
                .font(.system(size: size, weight: weight))
                .foregroundStyle(AppTheme.ink)
            Spacer()
        }
        .padding(.horizontal, 10)
        .frame(height: 24)
    }

    private func focusMap() {
        mapPosition = .region(routeRegion)
    }

    private var routeRegion: MKCoordinateRegion {
        let coordinates = viewModel.displayedRouteCoordinates
        let latitudes = coordinates.map(\.latitude)
        let longitudes = coordinates.map(\.longitude)

        let center = CLLocationCoordinate2D(
            latitude: (latitudes.min()! + latitudes.max()!) / 2,
            longitude: (longitudes.min()! + longitudes.max()!) / 2
        )

        return MKCoordinateRegion(
            center: center,
            span: MKCoordinateSpan(
                latitudeDelta: max((latitudes.max()! - latitudes.min()!) * 1.8, 0.01),
                longitudeDelta: max((longitudes.max()! - longitudes.min()!) * 1.8, 0.01)
            )
        )
    }

    private var divider: some View {
        Rectangle()
            .fill(AppTheme.line)
            .frame(height: 1)
    }

    private var verticalDivider: some View {
        Rectangle()
            .fill(AppTheme.line)
            .frame(width: 1)
    }

    private var modeLabel: String {
        switch viewModel.snapshot.mode {
        case .walking:
            return "Walking"
        case .driving:
            return "Driving"
        case .cycling:
            return "Cycling"
        case .stationary:
            return "Waiting"
        }
    }

    private var modePicker: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Mode")
                .font(.caption.weight(.bold))
                .foregroundStyle(AppTheme.forest.opacity(0.8))
            Picker("Mode", selection: Binding(
                get: { viewModel.snapshot.mode },
                set: { viewModel.setMode($0) }
            )) {
                ForEach(CommuteMode.allCases) { mode in
                    Text(mode.title).tag(mode)
                }
            }
            .pickerStyle(.menu)
            .tint(AppTheme.ink)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
    }

    private var stressLabel: String {
        switch viewModel.displayedStressLevel {
        case 0...4:
            return "Low"
        case 5...7:
            return "Moderate"
        default:
            return "Elevated"
        }
    }

    private var heartRateLabel: String {
        if let heartRate = viewModel.displayedHeartRate {
            return "\(heartRate) bpm"
        }

        return "Unavailable"
    }

    private var stressArrow: String {
        viewModel.displayedStressLevel >= 7 ? "↑" : "→"
    }
}
