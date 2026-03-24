import Foundation

struct CommuteRecommendationEngine {
    func recommend(for snapshot: CommuteSnapshot) -> CommuteRecommendation {
        let routeTimeSaving = snapshot.currentTravelMinutes - snapshot.alternateTravelMinutes
        let elevatedStress = snapshot.stressLevel >= 7 || (snapshot.heartRate ?? 0) >= 105

        if elevatedStress && routeTimeSaving >= 4 {
            return CommuteRecommendation(
                kind: .takeCalmerRoute,
                title: "Switch to the quieter route",
                summary: "\(snapshot.alternateRouteName) cuts about \(routeTimeSaving) minutes and avoids the busiest segment.",
                confidence: 91
            )
        }

        if elevatedStress && snapshot.departureDelayMinutes > 0 {
            return CommuteRecommendation(
                kind: .leaveLater,
                title: "Delay departure by \(snapshot.departureDelayMinutes) minutes",
                summary: "Your stress signals are elevated. Waiting briefly should reduce traffic density and commute strain.",
                confidence: 84
            )
        }

        return CommuteRecommendation(
            kind: .stayOnRoute,
            title: "Current plan looks steady",
            summary: "Your route and timing look balanced right now. Keep monitoring conditions during the trip.",
            confidence: 72
        )
    }
}
