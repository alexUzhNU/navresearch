//
//  Route.swift
//  NavResearch
//
//  Created by Alex Gav on 22.10.2025.
//


import Foundation
import CoreLocation
import MapKit
import GoogleMaps

/// Represents a calculated route with waypoints and metadata
struct Route: Identifiable {
    let id = UUID()
    let waypoints: [Location]
    let totalDistance: Double
    let estimatedTime: TimeInterval
    let algorithmUsed: AlgorithmType
    let mapProvider: MapProvider
    
    // Time measurements
    let algorithmTime: TimeInterval    // Pure algorithm computation time (ordering locations)
    let apiTime: TimeInterval          // Time spent on map API calls (network + processing)
    let totalTime: TimeInterval        // Total time (algorithm + API)
    
    // Legacy property for backward compatibility
    var calculationTime: TimeInterval { totalTime }
    
    // Store actual route polylines for display
    var mkRoutes: [MKRoute]
    var gmsPaths: [GMSPath]
    
    init(waypoints: [Location], totalDistance: Double, estimatedTime: TimeInterval,
         algorithmUsed: AlgorithmType, mapProvider: MapProvider,
         algorithmTime: TimeInterval = 0, apiTime: TimeInterval = 0, totalTime: TimeInterval? = nil,
         mkRoutes: [MKRoute] = [], gmsPaths: [GMSPath] = []) {
        self.waypoints = waypoints
        self.totalDistance = totalDistance
        self.estimatedTime = estimatedTime
        self.algorithmUsed = algorithmUsed
        self.mapProvider = mapProvider
        self.algorithmTime = algorithmTime
        self.apiTime = apiTime
        self.totalTime = totalTime ?? (algorithmTime + apiTime)
        self.mkRoutes = mkRoutes
        self.gmsPaths = gmsPaths
    }
    
    // Legacy initializer for backward compatibility
    init(waypoints: [Location], totalDistance: Double, estimatedTime: TimeInterval,
         algorithmUsed: AlgorithmType, mapProvider: MapProvider, calculationTime: TimeInterval,
         mkRoutes: [MKRoute] = [], gmsPaths: [GMSPath] = []) {
        self.waypoints = waypoints
        self.totalDistance = totalDistance
        self.estimatedTime = estimatedTime
        self.algorithmUsed = algorithmUsed
        self.mapProvider = mapProvider
        self.algorithmTime = 0
        self.apiTime = calculationTime
        self.totalTime = calculationTime
        self.mkRoutes = mkRoutes
        self.gmsPaths = gmsPaths
    }
    
    /// Calculate total distance from waypoints
    static func calculateTotalDistance(waypoints: [Location]) -> Double {
        guard waypoints.count > 1 else { return 0 }
        
        var totalDistance: Double = 0
        for i in 0..<(waypoints.count - 1) {
            totalDistance += waypoints[i].distance(to: waypoints[i + 1])
        }
        return totalDistance
    }
    
    /// Estimate time based on average speed (50 km/h for simplicity)
    static func estimateTime(distance: Double) -> TimeInterval {
        let averageSpeedMetersPerSecond = 50.0 * 1000.0 / 3600.0 // 50 km/h to m/s
        return distance / averageSpeedMetersPerSecond
    }
    
    /// Format algorithm time for display (microseconds for fast algorithms)
    var formattedAlgorithmTime: String {
        if algorithmTime < 0.001 {
            return String(format: "%.0f µs", algorithmTime * 1_000_000)
        } else if algorithmTime < 1.0 {
            return String(format: "%.2f ms", algorithmTime * 1000)
        } else {
            return String(format: "%.2f s", algorithmTime)
        }
    }
    
    var formattedApiTime: String {
        if apiTime < 1.0 {
            return String(format: "%.0f ms", apiTime * 1000)
        } else {
            return String(format: "%.2f s", apiTime)
        }
    }
    
    var formattedTotalTime: String {
        if totalTime < 1.0 {
            return String(format: "%.0f ms", totalTime * 1000)
        } else {
            return String(format: "%.2f s", totalTime)
        }
    }
}

enum AlgorithmType: String, CaseIterable {
    case tspCustom = "TSP 2-Opt"
    case tsp3Opt = "TSP 3-Opt"
    case tspLibrary = "TSP DP (Optimal)"
    case greedyNearest = "Greedy Nearest"
    case appleDefault = "Apple Default"
    case googleDefault = "Google Optimized"
    
    var description: String {
        switch self {
        case .tspCustom:
            return "Nearest Neighbor + 2-opt local search (~95% optimal)"
        case .tsp3Opt:
            return "DP for ≤12, else NN + 2-opt + 3-opt (≥98% optimal)"
        case .tspLibrary:
            return "Dynamic Programming (100% optimal, ≤15 locations)"
        case .greedyNearest:
            return "Simple nearest neighbor, single start (~75-80% optimal)"
        case .appleDefault:
            return "Apple Maps routing (preserves input order)"
        case .googleDefault:
            return "Google Maps server-side waypoint optimization"
        }
    }
    
    var shortName: String {
        switch self {
        case .tspCustom: return "2-Opt"
        case .tsp3Opt: return "3-Opt"
        case .tspLibrary: return "DP"
        case .greedyNearest: return "Greedy"
        case .appleDefault: return "Apple"
        case .googleDefault: return "Google"
        }
    }
}

enum MapProvider: String, CaseIterable {
    case apple = "Apple Maps"
    case google = "Google Maps"
}

/// Result of algorithm comparison
struct AlgorithmComparison {
    let algorithm1: AlgorithmType
    let algorithm2: AlgorithmType
    let route1: Route
    let route2: Route
    let mapProvider: MapProvider
    
    var distanceDifference: Double {
        abs(route1.totalDistance - route2.totalDistance)
    }
    
    var timeDifference: TimeInterval {
        abs(route1.estimatedTime - route2.estimatedTime)
    }
    
    var calculationTimeDifference: TimeInterval {
        abs(route1.totalTime - route2.totalTime)
    }
    
    var algorithmTimeDifference: TimeInterval {
        abs(route1.algorithmTime - route2.algorithmTime)
    }
    
    var distanceDifferencePercentage: Double {
        let avg = (route1.totalDistance + route2.totalDistance) / 2
        return avg > 0 ? (distanceDifference / avg) * 100 : 0
    }
}
