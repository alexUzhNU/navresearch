//
//  Location.swift
//  NavResearch
//
//  Created by Alex Gav on 22.10.2025.
//

import Foundation
import CoreLocation
import MapKit

/// Represents a location with coordinates and optional metadata
struct Location: Identifiable, Equatable, Hashable {
    let coordinate: CLLocationCoordinate2D
    let name: String
    let address: String?
    
    var id: String {
        "\(name)_\(coordinate.latitude)_\(coordinate.longitude)"
    }
    
    init(coordinate: CLLocationCoordinate2D, name: String, address: String? = nil) {
        self.coordinate = coordinate
        self.name = name
        self.address = address
    }
    
    init(latitude: Double, longitude: Double, name: String, address: String? = nil) {
        self.coordinate = CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
        self.name = name
        self.address = address
    }
    
    // Equatable based only on id
    static func == (lhs: Location, rhs: Location) -> Bool {
        lhs.id == rhs.id
    }
    
    // Hashable consistent with Equatable (also only id)
    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
    
    /// Distance to another location in meters
    func distance(to other: Location) -> Double {
        let location1 = CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude)
        let location2 = CLLocation(latitude: other.coordinate.latitude, longitude: other.coordinate.longitude)
        return location1.distance(from: location2)
    }
}

// MARK: - Sample Locations for Testing
extension Location {
    
    /// Basic Bay Area locations (8 locations)
    static let sampleLocations: [Location] = [
        Location(latitude: 37.7749, longitude: -122.4194, name: "San Francisco", address: "San Francisco, CA"),
        Location(latitude: 37.8716, longitude: -122.2727, name: "Berkeley", address: "Berkeley, CA"),
        Location(latitude: 37.4419, longitude: -122.1430, name: "Palo Alto", address: "Palo Alto, CA"),
        Location(latitude: 37.3688, longitude: -122.0363, name: "Sunnyvale", address: "Sunnyvale, CA"),
        Location(latitude: 37.3382, longitude: -121.8863, name: "San Jose", address: "San Jose, CA"),
        Location(latitude: 37.8044, longitude: -122.2712, name: "Oakland", address: "Oakland, CA"),
        Location(latitude: 37.6879, longitude: -122.4702, name: "Daly City", address: "Daly City, CA"),
        Location(latitude: 37.5485, longitude: -121.9886, name: "Fremont", address: "Fremont, CA")
    ]
    
    /// Extended Bay Area locations (15 locations) - good for testing DP algorithm limits
    static let extendedBayAreaLocations: [Location] = [
        // Core cities
        Location(latitude: 37.7749, longitude: -122.4194, name: "San Francisco", address: "San Francisco, CA"),
        Location(latitude: 37.8716, longitude: -122.2727, name: "Berkeley", address: "Berkeley, CA"),
        Location(latitude: 37.8044, longitude: -122.2712, name: "Oakland", address: "Oakland, CA"),
        Location(latitude: 37.3382, longitude: -121.8863, name: "San Jose", address: "San Jose, CA"),
        
        // Peninsula
        Location(latitude: 37.4419, longitude: -122.1430, name: "Palo Alto", address: "Palo Alto, CA"),
        Location(latitude: 37.3688, longitude: -122.0363, name: "Sunnyvale", address: "Sunnyvale, CA"),
        Location(latitude: 37.4848, longitude: -122.2281, name: "Redwood City", address: "Redwood City, CA"),
        Location(latitude: 37.5585, longitude: -122.2711, name: "San Mateo", address: "San Mateo, CA"),
        Location(latitude: 37.6879, longitude: -122.4702, name: "Daly City", address: "Daly City, CA"),
        
        // East Bay
        Location(latitude: 37.5485, longitude: -121.9886, name: "Fremont", address: "Fremont, CA"),
        Location(latitude: 37.6688, longitude: -122.0808, name: "Hayward", address: "Hayward, CA"),
        Location(latitude: 37.9161, longitude: -122.3108, name: "Richmond", address: "Richmond, CA"),
        Location(latitude: 37.9020, longitude: -122.0618, name: "Walnut Creek", address: "Walnut Creek, CA"),
        
        // South Bay
        Location(latitude: 37.4013, longitude: -122.1097, name: "Mountain View", address: "Mountain View, CA"),
        Location(latitude: 37.3541, longitude: -121.9552, name: "Santa Clara", address: "Santa Clara, CA")
    ]
    
    /// Large test set (20 locations) - will force DP to fall back to 2-opt
    static let largeBayAreaLocations: [Location] = extendedBayAreaLocations + [
        Location(latitude: 37.2358, longitude: -121.9624, name: "Campbell", address: "Campbell, CA"),
        Location(latitude: 37.2529, longitude: -122.0257, name: "Saratoga", address: "Saratoga, CA"),
        Location(latitude: 37.3183, longitude: -122.0452, name: "Cupertino", address: "Cupertino, CA"),
        Location(latitude: 37.5630, longitude: -122.3255, name: "San Carlos", address: "San Carlos, CA"),
        Location(latitude: 37.6541, longitude: -122.4078, name: "South SF", address: "South San Francisco, CA")
    ]
    
    /// San Francisco landmarks (for detailed city routing)
    static let sfLandmarks: [Location] = [
        Location(latitude: 37.8087, longitude: -122.4098, name: "Golden Gate Bridge", address: "Golden Gate Bridge, San Francisco"),
        Location(latitude: 37.8029, longitude: -122.4484, name: "Presidio", address: "Presidio, San Francisco"),
        Location(latitude: 37.8019, longitude: -122.4189, name: "Fisherman's Wharf", address: "Fisherman's Wharf, San Francisco"),
        Location(latitude: 37.7956, longitude: -122.3933, name: "Ferry Building", address: "Ferry Building, San Francisco"),
        Location(latitude: 37.7879, longitude: -122.4074, name: "Union Square", address: "Union Square, San Francisco"),
        Location(latitude: 37.7694, longitude: -122.4862, name: "Ocean Beach", address: "Ocean Beach, San Francisco"),
        Location(latitude: 37.7694, longitude: -122.4668, name: "Golden Gate Park", address: "Golden Gate Park, San Francisco"),
        Location(latitude: 37.7599, longitude: -122.4148, name: "Mission District", address: "Mission District, San Francisco"),
        Location(latitude: 37.7525, longitude: -122.4476, name: "Twin Peaks", address: "Twin Peaks, San Francisco"),
        Location(latitude: 37.7616, longitude: -122.4349, name: "Castro", address: "Castro, San Francisco")
    ]
    
    /// Delivery simulation route (warehouse + customers)
    static let deliveryRoute: [Location] = [
        Location(latitude: 37.7749, longitude: -122.4194, name: "Warehouse", address: "Distribution Center, SF"),
        Location(latitude: 37.7897, longitude: -122.4089, name: "Customer 1", address: "North Beach"),
        Location(latitude: 37.7599, longitude: -122.4148, name: "Customer 2", address: "Mission"),
        Location(latitude: 37.7530, longitude: -122.4186, name: "Customer 3", address: "Castro"),
        Location(latitude: 37.7609, longitude: -122.4350, name: "Customer 4", address: "Haight"),
        Location(latitude: 37.7833, longitude: -122.4167, name: "Customer 5", address: "Tenderloin"),
        Location(latitude: 37.7749, longitude: -122.3949, name: "Customer 6", address: "SOMA"),
        Location(latitude: 37.7989, longitude: -122.4075, name: "Customer 7", address: "Russian Hill"),
        Location(latitude: 37.8024, longitude: -122.4058, name: "Customer 8", address: "Fisherman's Wharf"),
        Location(latitude: 37.7879, longitude: -122.4324, name: "Customer 9", address: "Pacific Heights"),
        Location(latitude: 37.7694, longitude: -122.4530, name: "Customer 10", address: "Sunset"),
        Location(latitude: 37.7284, longitude: -122.4425, name: "Customer 11", address: "Ingleside")
    ]
    
    /// Clustered locations (tests algorithm behavior with natural groupings)
    static let clusteredLocations: [Location] = [
        // Cluster 1: Downtown SF
        Location(latitude: 37.7879, longitude: -122.4074, name: "Downtown 1", address: "Financial District"),
        Location(latitude: 37.7849, longitude: -122.4094, name: "Downtown 2", address: "SOMA North"),
        Location(latitude: 37.7819, longitude: -122.4114, name: "Downtown 3", address: "SOMA South"),
        
        // Cluster 2: Oakland
        Location(latitude: 37.8044, longitude: -122.2712, name: "Oakland 1", address: "Downtown Oakland"),
        Location(latitude: 37.8104, longitude: -122.2682, name: "Oakland 2", address: "Lake Merritt"),
        Location(latitude: 37.7984, longitude: -122.2752, name: "Oakland 3", address: "Jack London"),
        
        // Cluster 3: San Jose
        Location(latitude: 37.3382, longitude: -121.8863, name: "SJ 1", address: "Downtown SJ"),
        Location(latitude: 37.3352, longitude: -121.8903, name: "SJ 2", address: "SJ South"),
        Location(latitude: 37.3412, longitude: -121.8823, name: "SJ 3", address: "SJ North"),
        
        // Outliers (far from clusters)
        Location(latitude: 37.9161, longitude: -122.3108, name: "Richmond", address: "Far North"),
        Location(latitude: 37.2358, longitude: -121.9624, name: "Campbell", address: "Far South")
    ]
    
    // MARK: - New York City Locations (30+ places)
    
    /// Manhattan landmarks and neighborhoods (32 locations)
    /// Perfect for testing 3-opt algorithm performance
    static let newYorkLocations: [Location] = [
        // Midtown Manhattan
        Location(latitude: 40.7484, longitude: -73.9857, name: "Empire State", address: "Empire State Building, NYC"),
        Location(latitude: 40.7587, longitude: -73.9787, name: "Rockefeller", address: "Rockefeller Center, NYC"),
        Location(latitude: 40.7527, longitude: -73.9772, name: "Grand Central", address: "Grand Central Terminal, NYC"),
        Location(latitude: 40.7580, longitude: -73.9855, name: "Times Square", address: "Times Square, NYC"),
        
        // Upper Manhattan
        Location(latitude: 40.7794, longitude: -73.9632, name: "Met Museum", address: "Metropolitan Museum, NYC"),
        Location(latitude: 40.7812, longitude: -73.9665, name: "Guggenheim", address: "Guggenheim Museum, NYC"),
        Location(latitude: 40.7829, longitude: -73.9654, name: "Central Park N", address: "Central Park North, NYC"),
        Location(latitude: 40.7736, longitude: -73.9712, name: "Central Park S", address: "Central Park South, NYC"),
        Location(latitude: 40.7851, longitude: -73.9683, name: "Reservoir", address: "Central Park Reservoir, NYC"),
        Location(latitude: 40.7799, longitude: -73.9553, name: "Upper East", address: "Upper East Side, NYC"),
        
        // Lower Manhattan
        Location(latitude: 40.7128, longitude: -74.0060, name: "Wall Street", address: "Wall Street, NYC"),
        Location(latitude: 40.7115, longitude: -74.0134, name: "WTC Memorial", address: "9/11 Memorial, NYC"),
        Location(latitude: 40.7074, longitude: -74.0113, name: "Statue Ferry", address: "Statue of Liberty Ferry, NYC"),
        Location(latitude: 40.7127, longitude: -74.0134, name: "Brookfield", address: "Brookfield Place, NYC"),
        Location(latitude: 40.7264, longitude: -74.0014, name: "SoHo", address: "SoHo, NYC"),
        Location(latitude: 40.7308, longitude: -73.9973, name: "NYU", address: "NYU, NYC"),
        Location(latitude: 40.7335, longitude: -74.0027, name: "Washington Sq", address: "Washington Square, NYC"),
        
        // Chelsea & West Side
        Location(latitude: 40.7480, longitude: -74.0048, name: "Hudson Yards", address: "Hudson Yards, NYC"),
        Location(latitude: 40.7506, longitude: -74.0074, name: "High Line N", address: "High Line North, NYC"),
        Location(latitude: 40.7420, longitude: -74.0048, name: "High Line S", address: "High Line South, NYC"),
        Location(latitude: 40.7425, longitude: -74.0061, name: "Chelsea Mkt", address: "Chelsea Market, NYC"),
        Location(latitude: 40.7501, longitude: -73.9972, name: "MSG", address: "Madison Square Garden, NYC"),
        
        // Brooklyn (nearby)
        Location(latitude: 40.7061, longitude: -73.9969, name: "Brooklyn Br", address: "Brooklyn Bridge, NYC"),
        Location(latitude: 40.6892, longitude: -73.9857, name: "Brooklyn Hts", address: "Brooklyn Heights, NYC"),
        Location(latitude: 40.6782, longitude: -73.9442, name: "Prospect Park", address: "Prospect Park, Brooklyn"),
        Location(latitude: 40.6602, longitude: -73.9690, name: "Barclays", address: "Barclays Center, Brooklyn")
    ]
}
