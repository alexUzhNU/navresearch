//
//  GreedySolver.swift
//  NavResearch
//
//  Created by Alex Gav on 15.10.2025.
//


import Foundation
import CoreLocation


/// Greedy nearest-neighbor solver for multi-location routing.
/// Simple, fast algorithm - always picks the nearest unvisited location.
///
/// Time Complexity: O(n²)
/// Quality: ~75-80% of optimal (depends on data, can be worse for clustered locations)
/// Use case: When speed matters more than route quality
class GreedySolver {
    
    /// Find route visiting all locations using nearest-neighbor heuristic
    /// Always starts from first location and greedily picks nearest unvisited
    /// 
    /// - Parameter locations: Locations to visit
    /// - Parameter start: Optional starting location (defaults to first)
    /// - Returns: Ordered route visiting all locations (NO return to start)
    static func findOptimalRoute(locations: [Location], start: Location? = nil) -> [Location] {
        guard locations.count > 1 else { return locations }
        
        let startLocation = start ?? locations[0]
        
        var visited = [Bool](repeating: false, count: locations.count)
        var route: [Location] = []
        route.reserveCapacity(locations.count)
        
        // Find start index and mark as visited
        var currentIndex = 0
        for (index, loc) in locations.enumerated() {
            if loc.id == startLocation.id {
                currentIndex = index
                break
            }
        }
        
        visited[currentIndex] = true
        route.append(locations[currentIndex])
        var current = locations[currentIndex]
        var visitedCount = 1
        
        // Greedy nearest-neighbor: always go to the closest unvisited location
        while visitedCount < locations.count {
            var nearestIndex = -1
            var minDistance = Double.infinity
            
            // Find nearest unvisited location
            for (index, location) in locations.enumerated() {
                if visited[index] { continue }
                
                let distance = current.distance(to: location)
                if distance < minDistance {
                    minDistance = distance
                    nearestIndex = index
                }
            }
            
            if nearestIndex >= 0 {
                visited[nearestIndex] = true
                route.append(locations[nearestIndex])
                current = locations[nearestIndex]
                visitedCount += 1
            } else {
                break
            }
        }
        
        return route
    }
    
    static func calculateRouteDistance(_ route: [Location]) -> Double {
        guard route.count > 1 else { return 0 }
        
        var total: Double = 0
        for i in 0..<(route.count - 1) {
            total += route[i].distance(to: route[i + 1])
        }
        return total
    }
}
