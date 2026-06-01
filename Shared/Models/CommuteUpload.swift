import Foundation

struct CommuteUpload: Codable {
    let routeName: String
    let destinationName: String
    let eta: Int
    let distanceText: String
    let stressLevel: Int
    let crowdLevel: String
    let mode: String
    let heartRate: Int?
    let bluetoothStatus: String
    let healthStatus: String
    let locationPermission: String
    let currentLatitude: Double?
    let currentLongitude: Double?
    let destinationLatitude: Double?
    let destinationLongitude: Double?
    let enabledSignals: [String]
    let timestamp: Date
}
