import CoreLocation
import MapKit

struct RoutePlan {
    let name: String
    let travelMinutes: Int
    let distanceMeters: CLLocationDistance
    let expectedTrafficDelayMinutes: Int
    let coordinates: [CLLocationCoordinate2D]
}
