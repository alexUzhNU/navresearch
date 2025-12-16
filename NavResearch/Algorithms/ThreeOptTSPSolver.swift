//
//  ThreeOptTSPSolver.swift
//  NavResearch
//
//  Created by Alex Gav on 01.12.2025.
//

import Foundation
import CoreLocation

/// Optimized 3-opt TSP Solver
/// 
/// 3-opt is an improvement algorithm that considers removing 3 edges from a tour
/// and reconnecting the resulting segments in all possible ways (8 configurations).
/// 
/// This finds better solutions than 2-opt because it can escape local minima
/// that require changing 3 edges simultaneously.
///
/// Time Complexity: O(n³) per iteration
/// Space Complexity: O(n)
class ThreeOptTSPSolver {
    
    // MARK: - Distance Cache
    
    /// Pre-computed distance matrix for O(1) lookups
    private var distanceMatrix: [[Double]] = []
    
    /// Build distance matrix for all location pairs
    private func buildDistanceMatrix(locations: [Location]) {
        let n = locations.count
        distanceMatrix = Array(repeating: Array(repeating: 0.0, count: n), count: n)
        
        for i in 0..<n {
            for j in (i+1)..<n {
                let dist = locations[i].distance(to: locations[j])
                distanceMatrix[i][j] = dist
                distanceMatrix[j][i] = dist
            }
        }
    }
    
    /// Get distance between two indices (O(1) lookup)
    @inline(__always)
    private func distance(_ i: Int, _ j: Int) -> Double {
        return distanceMatrix[i][j]
    }
    
    // MARK: - Main Algorithm
    
    /// Solve TSP using the best approach based on problem size
    /// - For n <= 12: Use Dynamic Programming (optimal)
    /// - For n > 12: Use Nearest Neighbor + 2-opt + 3-opt
    /// - Parameter locations: Array of locations to visit
    /// - Returns: Optimized route
    func solve(locations: [Location]) -> [Location] {
        guard locations.count > 3 else { return locations }
        
        let n = locations.count
        
        // For small problems, use DP for guaranteed optimal
        if n <= 12 {
            return TSPSolver.solveDynamicProgramming(locations: locations, returnToStart: false)
        }
        
        // Build distance matrix for fast lookups
        buildDistanceMatrix(locations: locations)
        
        // Step 1: Get initial tour using Nearest Neighbor
        var tour = nearestNeighborTour(n: n)
        
        // Step 2: Improve with 2-opt first (faster, gets close to good solution)
        tour = improve2Opt(tour: tour)
        
        // Step 3: Further improve with 3-opt (slower, but finds better solutions)
        tour = improve3Opt(tour: tour)
        
        // Step 4: Final 2-opt pass (sometimes 3-opt opens new 2-opt opportunities)
        tour = improve2Opt(tour: tour)
        
        // Convert indices back to locations
        return tour.map { locations[$0] }
    }
    
    // MARK: - Nearest Neighbor Initial Tour
    
    /// Generate initial tour using nearest neighbor heuristic
    private func nearestNeighborTour(n: Int) -> [Int] {
        var tour: [Int] = []
        tour.reserveCapacity(n)
        
        var visited = [Bool](repeating: false, count: n)
        
        // Start from index 0
        var current = 0
        tour.append(current)
        visited[current] = true
        
        for _ in 1..<n {
            var nearest = -1
            var minDist = Double.infinity
            
            for j in 0..<n {
                if !visited[j] {
                    let d = distance(current, j)
                    if d < minDist {
                        minDist = d
                        nearest = j
                    }
                }
            }
            
            if nearest >= 0 {
                tour.append(nearest)
                visited[nearest] = true
                current = nearest
            }
        }
        
        return tour
    }
    
    // MARK: - 2-opt Improvement
    
    /// Improve tour using 2-opt moves
    /// 2-opt reverses a segment of the tour if it reduces total distance
    private func improve2Opt(tour: [Int]) -> [Int] {
        var currentTour = tour
        let n = currentTour.count
        var improved = true
        var iterations = 0
        let maxIterations = 100 // Prevent infinite loops
        
        while improved && iterations < maxIterations {
            improved = false
            iterations += 1
            
            for i in 0..<(n - 2) {
                for j in (i + 2)..<n {
                    // Skip if adjacent (would create invalid tour)
                    if j == i + 1 { continue }
                    
                    // For open path (no return to start), calculate full path distance
                    // This is more accurate than edge-only comparison
                    let currentDistance = calculatePathDistance(currentTour)
                    
                    var newTour = currentTour
                    // Reverse segment from i+1 to j
                    var left = i + 1
                    var right = j
                    while left < right {
                        newTour.swapAt(left, right)
                        left += 1
                        right -= 1
                    }
                    
                    let newDistance = calculatePathDistance(newTour)
                    
                    if newDistance < currentDistance - 1e-10 {
                        currentTour = newTour
                        improved = true
                    }
                }
            }
        }
        
        return currentTour
    }
    
    /// Calculate total path distance (open path, no return to start)
    private func calculatePathDistance(_ tour: [Int]) -> Double {
        guard tour.count > 1 else { return 0 }
        var total: Double = 0
        for i in 0..<(tour.count - 1) {
            total += distance(tour[i], tour[i + 1])
        }
        return total
    }
    
    // MARK: - 3-opt Improvement
    
    /// Improve tour using 3-opt moves
    /// 3-opt removes 3 edges and tries all 8 ways to reconnect the 3 segments
    private func improve3Opt(tour: [Int]) -> [Int] {
        var currentTour = tour
        let n = currentTour.count
        var improved = true
        var iterations = 0
        let maxIterations = 100 // Increased from 50 for better optimization
        
        // For very large tours, use segment-limited 3-opt
        let useSegmentLimit = n > 40
        let segmentLimit = min(20, n / 2)
        
        while improved && iterations < maxIterations {
            improved = false
            iterations += 1
            
            // Try all combinations of 3 edges to remove
            for i in 0..<(n - 4) {
                let jStart = i + 2
                let jEnd = useSegmentLimit ? min(i + segmentLimit, n - 2) : (n - 2)
                
                for j in jStart..<jEnd {
                    let kStart = j + 2
                    let kEnd = useSegmentLimit ? min(j + segmentLimit, n) : n
                    
                    for k in kStart..<kEnd {
                        // Don't consider if k wraps around to i
                        if k >= n - 1 && i == 0 { continue }
                        
                        // Calculate current path distance
                        let currentDistance = calculatePathDistance(currentTour)
                        
                        // Try all 3-opt reconnection options and find the best one
                        var bestOption = 0
                        var bestDistance = currentDistance
                        
                        for option in 1...7 {
                            let newTour = apply3OptMove(
                                tour: currentTour, i: i, j: j, k: k,
                                option: option, n: n
                            )
                            let newDistance = calculatePathDistance(newTour)
                            
                            if newDistance < bestDistance - 1e-10 {
                                bestDistance = newDistance
                                bestOption = option
                            }
                        }
                        
                        if bestOption > 0 {
                            currentTour = apply3OptMove(
                                tour: currentTour, i: i, j: j, k: k,
                                option: bestOption, n: n
                            )
                            improved = true
                        }
                    }
                }
            }
        }
        
        return currentTour
    }
    
    /// Apply a 3-opt move based on the selected option
    private func apply3OptMove(tour: [Int], i: Int, j: Int, k: Int, option: Int, n: Int) -> [Int] {
        // Segments:
        // Segment A: tour[0...i]
        // Segment B: tour[i+1...j]
        // Segment C: tour[j+1...k]
        // Segment D: tour[k+1...n-1]
        
        let segA = Array(tour[0...i])
        let segB = Array(tour[(i+1)...j])
        let segC = Array(tour[(j+1)...k])
        let segD = k + 1 < n ? Array(tour[(k+1)...(n-1)]) : []
        
        var newTour: [Int]
        
        switch option {
        case 1: // a-c, b-d, e-f: reverse segment B
            newTour = segA + segB.reversed() + segC + segD
            
        case 2: // a-b, c-e, d-f: reverse segment C
            newTour = segA + segB + segC.reversed() + segD
            
        case 3: // a-e, c-d, b-f: move segment C before segment B
            newTour = segA + segC + segB + segD
            
        case 4: // a-c, b-e, d-f: reverse both B and C
            newTour = segA + segB.reversed() + segC.reversed() + segD
            
        case 5: // a-e, d-b, c-f: reverse B, swap B and C
            newTour = segA + segC + segB.reversed() + segD
            
        case 6: // a-d, e-c, b-f: reverse C, swap B and C
            newTour = segA + segC.reversed() + segB + segD
            
        case 7: // a-d, e-b, c-f: reverse both, swap B and C
            newTour = segA + segC.reversed() + segB.reversed() + segD
            
        default:
            newTour = tour
        }
        
        return newTour
    }
    
    // MARK: - Utility Methods
    
    /// Calculate total tour distance
    func calculateTourDistance(tour: [Int]) -> Double {
        guard tour.count > 1 else { return 0 }
        
        var total: Double = 0
        for i in 0..<tour.count {
            let next = (i + 1) % tour.count
            total += distance(tour[i], tour[next])
        }
        return total
    }
    
    /// Calculate total distance for location array
    static func calculateRouteDistance(_ route: [Location]) -> Double {
        guard route.count > 1 else { return 0 }
        
        var total: Double = 0
        for i in 0..<(route.count - 1) {
            total += route[i].distance(to: route[i + 1])
        }
        return total
    }
}

// MARK: - Static Convenience Methods

extension ThreeOptTSPSolver {
    
    /// Static method to solve TSP with 3-opt
    static func findOptimalRoute(locations: [Location]) -> [Location] {
        let solver = ThreeOptTSPSolver()
        return solver.solve(locations: locations)
    }
}
