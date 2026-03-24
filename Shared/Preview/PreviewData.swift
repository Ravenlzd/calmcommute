import Foundation

enum PreviewData {
    static let sampleSnapshot = CommuteSnapshot(
        currentRouteName: "Inner Ring Road",
        alternateRouteName: "Riverside Loop",
        currentTravelMinutes: 41,
        alternateTravelMinutes: 33,
        stressLevel: 8,
        heartRate: 112,
        departureDelayMinutes: 12,
        mode: .driving,
        hasWatchSignal: true,
        hasHeadphonesSignal: true,
        lastUpdated: .now
    )

    static let rotatingSnapshots: [CommuteSnapshot] = [
        sampleSnapshot,
        CommuteSnapshot(
            currentRouteName: "Central Tram Link",
            alternateRouteName: "Garden District Walk",
            currentTravelMinutes: 26,
            alternateTravelMinutes: 24,
            stressLevel: 7,
            heartRate: 98,
            departureDelayMinutes: 8,
            mode: .walking,
            hasWatchSignal: true,
            hasHeadphonesSignal: false,
            lastUpdated: .now
        ),
        CommuteSnapshot(
            currentRouteName: "North Cycle Corridor",
            alternateRouteName: "Canal Path",
            currentTravelMinutes: 29,
            alternateTravelMinutes: 31,
            stressLevel: 4,
            heartRate: 92,
            departureDelayMinutes: 0,
            mode: .cycling,
            hasWatchSignal: false,
            hasHeadphonesSignal: true,
            lastUpdated: .now
        )
    ]
}
