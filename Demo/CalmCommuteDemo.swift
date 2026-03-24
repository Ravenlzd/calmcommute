import Foundation

@main
struct CalmCommuteDemo {
    static func main() {
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        formatter.dateStyle = .none

        let snapshots = [
            CommuteSnapshot(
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

        let engine = CommuteRecommendationEngine()

        print("CalmCommute demo\n")

        for snapshot in snapshots {
            let recommendation = engine.recommend(for: snapshot)
            print("Updated: \(formatter.string(from: snapshot.lastUpdated))")
            print("Mode: \(snapshot.mode.title)")
            print("Current route: \(snapshot.currentRouteName) (\(snapshot.currentTravelMinutes) min)")
            print("Alternate route: \(snapshot.alternateRouteName) (\(snapshot.alternateTravelMinutes) min)")
            print("Stress level: \(snapshot.stressLevel)/10")
            if let heartRate = snapshot.heartRate {
                print("Heart rate: \(heartRate) bpm")
            }
            print("Recommendation: \(recommendation.title)")
            print("Why: \(recommendation.summary)")
            print("Confidence: \(recommendation.confidence)%")
            print("")
        }
    }
}
