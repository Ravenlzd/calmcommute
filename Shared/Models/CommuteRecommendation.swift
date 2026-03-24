import Foundation

enum RecommendationKind: String {
    case stayOnRoute
    case leaveLater
    case takeCalmerRoute
}

struct CommuteRecommendation {
    let kind: RecommendationKind
    let title: String
    let summary: String
    let confidence: Int
}
