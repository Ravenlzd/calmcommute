import Foundation

struct CommuteUpload: Codable {
    let routeName: String
    let eta: Int
    let stressLevel: Int
    let mode: String
    let timestamp: Date
}
