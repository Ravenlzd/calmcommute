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
                }
                .padding(.horizontal, 18)
                .padding(.top, 16)
                .padding(.bottom, 30)
            }
            .background(backgroundLayer.ignoresSafeArea())
            .navigationTitle("CalmCommute")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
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
        AppTheme.background
    }

    private var heroCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(viewModel.statusTitle)
                .font(.caption.weight(.semibold))
                .foregroundStyle(AppTheme.secondaryText)

            Text(viewModel.hasStartedCommute ? "Commute in progress" : "Plan a calmer route")
                .font(.system(size: 30, weight: .bold))
                .foregroundStyle(AppTheme.ink)

            Text(viewModel.statusSummary)
                .font(.subheadline)
                .foregroundStyle(AppTheme.secondaryText)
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
                            .tint(AppTheme.ink)
                            .focused($destinationFieldFocused)
                            .padding(.horizontal, 14)
                            .frame(height: 46)
                            .background(
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .fill(AppTheme.panel)
                                    .stroke(AppTheme.line, lineWidth: 1)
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
                                        .fill(AppTheme.ink)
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
                                .fill(AppTheme.ink)
                        )
                    }
                    .buttonStyle(.plain)
                    .disabled(viewModel.isPlanningRoute)

                    Text(viewModel.routeStatus)
                        .font(.footnote)
                        .foregroundStyle(AppTheme.secondaryText)
                }

                VStack(spacing: 0) {
                    HStack {
                        routeText("From", viewModel.currentLocationName)
                        Spacer()
                        Image(systemName: "arrow.right")
                            .foregroundStyle(AppTheme.secondaryText)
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
                        markerBubble(symbol: "location.fill", tint: AppTheme.ink)
                    }

                    Annotation(viewModel.destinationName, coordinate: viewModel.universityCoordinate) {
                        markerBubble(symbol: "flag.fill", tint: AppTheme.ink)
                    }

                    MapPolyline(coordinates: viewModel.displayedRouteCoordinates)
                        .stroke(AppTheme.ink, style: StrokeStyle(lineWidth: 6, lineCap: .round, lineJoin: .round))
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
                sectionTitle("Trip")

                Text(viewModel.recommendation.title)
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(AppTheme.ink)

                Text(viewModel.recommendation.summary)
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.secondaryText)

                HStack(spacing: 12) {
                    if viewModel.hasStartedCommute {
                        Button {
                            viewModel.finishCommute()
                        } label: {
                            actionButtonLabel("Finish trip", tint: AppTheme.ink, filled: true)
                        }
                        .buttonStyle(.plain)

                        Button {
                            viewModel.cancelCommute()
                        } label: {
                            actionButtonLabel("Cancel", tint: AppTheme.ink, filled: false)
                        }
                        .buttonStyle(.plain)
                    } else {
                        Button {
                            viewModel.chooseCalmerRoute()
                            focusMap()
                        } label: {
                            actionButtonLabel("Calmer route", tint: AppTheme.ink, filled: viewModel.isUsingCalmerRoute)
                        }
                        .buttonStyle(.plain)

                        Button {
                            viewModel.startCommute()
                            if let directionsURL = viewModel.appleMapsDirectionsURL {
                                openURL(directionsURL)
                            }
                        } label: {
                            actionButtonLabel("Start trip", tint: AppTheme.ink, filled: true)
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
                            .tint(AppTheme.ink)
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
                    .foregroundStyle(AppTheme.secondaryText)
            }
        }
    }

    private var cardShell: some View {
        RoundedRectangle(cornerRadius: 8, style: .continuous)
            .fill(AppTheme.panel)
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .stroke(AppTheme.line, lineWidth: 1)
            )
    }

    private var infoPanel: some View {
        RoundedRectangle(cornerRadius: 8, style: .continuous)
            .fill(AppTheme.panel)
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .stroke(AppTheme.line, lineWidth: 1)
            )
    }

    private func card<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        content()
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(20)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(AppTheme.panel)
                    .overlay(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .stroke(AppTheme.line, lineWidth: 1)
                    )
            )
    }

    private func sectionTitle(_ title: String) -> some View {
        Text(title)
            .font(.title3.weight(.bold))
            .foregroundStyle(AppTheme.ink)
    }

    private func routeText(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.caption.weight(.bold))
                .foregroundStyle(AppTheme.secondaryText)
            Text(value)
                .font(.headline.weight(.semibold))
                .foregroundStyle(AppTheme.ink)
        }
    }

    private func metricBox(title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption.weight(.bold))
                .foregroundStyle(AppTheme.secondaryText)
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
                .foregroundStyle(AppTheme.secondaryText)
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
                .foregroundStyle(AppTheme.secondaryText)
            Text(value)
                .font(.headline)
                .foregroundStyle(AppTheme.ink)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(AppTheme.mist)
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
                        .fill(active ? AppTheme.ink : AppTheme.mist)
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
                    .fill(filled ? tint : AppTheme.panel)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(tint, lineWidth: filled ? 0 : 1.4)
            )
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

    private var modePicker: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Mode")
                .font(.caption.weight(.bold))
                .foregroundStyle(AppTheme.secondaryText)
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
        case 1...2:
            return "Low"
        case 3...4:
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

}
