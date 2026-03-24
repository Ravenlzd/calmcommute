import Foundation

enum CommuteMode: String, CaseIterable, Identifiable {
    case walking
    case driving
    case cycling
    case stationary

    var id: String { rawValue }

    var title: String {
        rawValue.capitalized
    }
}

struct CommuteSnapshot {
    let currentRouteName: String
    let alternateRouteName: String
    let currentTravelMinutes: Int
    let alternateTravelMinutes: Int
    let stressLevel: Int
    let heartRate: Int?
    let departureDelayMinutes: Int
    let mode: CommuteMode
    let hasWatchSignal: Bool
    let hasHeadphonesSignal: Bool
    let lastUpdated: Date
}
