//
//  TSPSolver.swift
//  NavResearch
//
//  Created by Alex Gav on 19.10.2025.
//


import Foundation
import CoreLocation

/// Custom implementation of Traveling Salesman Problem solver
/// 
/// TSP finds the optimal order to visit all locations, minimizing total distance.
/// By default, this implementation does NOT return to start (one-way trip).
/// Set `returnToStart: true` if you need a round-trip circuit.
class TSPSolver {
    
    /// Solve TSP using nearest neighbor heuristic
    /// - Parameters:
    ///   - locations: Array of locations to visit
    ///   - startIndex: Index of starting location (default 0)
    ///   - returnToStart: Whether to return to starting point (default false)
    /// - Returns: Ordered array of locations representing the optimized route
    static func solveNearestNeighbor(locations: [Location], startIndex: Int = 0, returnToStart: Bool = false) -> [Location] {
        guard locations.count > 2 else { return locations }
        
        var unvisited = locations
        var route: [Location] = []
        
        // Start from the specified location
        var current = unvisited.remove(at: min(startIndex, unvisited.count - 1))
        route.append(current)
        
        // Visit nearest unvisited location until all are visited
        while !unvisited.isEmpty {
            var nearestIndex = 0
            var minDistance = Double.infinity
            
            for (index, location) in unvisited.enumerated() {
                let distance = current.distance(to: location)
                if distance < minDistance {
                    minDistance = distance
                    nearestIndex = index
                }
            }
            
            current = unvisited.remove(at: nearestIndex)
            route.append(current)
        }
        
        // Optionally return to start (complete the circuit)
        if returnToStart, let start = route.first, route.count > 1 {
            route.append(start)
        }
        
        return route
    }
    
    /// Solve TSP using 2-opt improvement heuristic
    /// - Parameters:
    ///   - locations: Array of locations to visit
    ///   - returnToStart: Whether to return to starting point (default false)
    /// - Returns: Optimized route
    static func solve2Opt(locations: [Location], returnToStart: Bool = false) -> [Location] {
        guard locations.count > 3 else { return locations }
        
        if returnToStart {
            // For round-trip, optimize the full circuit
            return solve2OptCircuit(locations: locations)
        } else {
            // For one-way trip, optimize path without return
            return solve2OptPath(locations: locations)
        }
    }
    
    /// 2-opt for closed circuit (round trip)
    private static func solve2OptCircuit(locations: [Location]) -> [Location] {
        // Start with nearest neighbor solution (with return to start)
        var route = solveNearestNeighbor(locations: locations, returnToStart: true)
        var improved = true
        
        while improved {
            improved = false
            
            for i in 1..<(route.count - 2) {
                for j in (i + 1)..<(route.count - 1) {
                    let currentDistance = route[i - 1].distance(to: route[i]) +
                                        route[j].distance(to: route[j + 1])
                    let newDistance = route[i - 1].distance(to: route[j]) +
                                    route[i].distance(to: route[j + 1])
                    
                    if newDistance < currentDistance {
                        route[i..<(j + 1)].reverse()
                        improved = true
                    }
                }
            }
        }
        
        return route
    }
    
    /// 2-opt for open path (one-way trip, no return to start)
    private static func solve2OptPath(locations: [Location]) -> [Location] {
        guard locations.count > 3 else { return locations }
        
        // Start with nearest neighbor solution (without return)
        var route = solveNearestNeighbor(locations: locations, returnToStart: false)
        var improved = true
        
        while improved {
            improved = false
            
            // For open path, we can swap any two edges except we don't have a closing edge
            for i in 0..<(route.count - 2) {
                for j in (i + 2)..<route.count {
                    // Try reversing segment [i+1...j]
                    let currentDistance = calculatePathDistance(route)
                    
                    var newRoute = route
                    newRoute[(i + 1)...j].reverse()
                    let newDistance = calculatePathDistance(newRoute)
                    
                    if newDistance < currentDistance {
                        route = newRoute
                        improved = true
                    }
                }
            }
        }
        
        return route
    }
    
    /// Calculate total distance of a path (not circuit)
    private static func calculatePathDistance(_ route: [Location]) -> Double {
        guard route.count > 1 else { return 0 }
        var total: Double = 0
        for i in 0..<(route.count - 1) {
            total += route[i].distance(to: route[i + 1])
        }
        return total
    }
    
    /// Solve TSP using dynamic programming (for small sets, < 15 locations)
    /// - Parameters:
    ///   - locations: Array of locations to visit
    ///   - returnToStart: Whether to return to starting point (default false)
    /// - Returns: Optimal route
    static func solveDynamicProgramming(locations: [Location], returnToStart: Bool = false) -> [Location] {
        let n = locations.count
        
        // For large sets, fall back to heuristic
        if n > 15 {
            return solve2Opt(locations: locations, returnToStart: returnToStart)
        }
        
        guard n > 2 else { return locations }
        
        if returnToStart {
            return solveDPCircuit(locations: locations)
        } else {
            return solveDPPath(locations: locations)
        }
    }
    
    /// DP solution for closed circuit
    private static func solveDPCircuit(locations: [Location]) -> [Location] {
        let n = locations.count
        
        // Create distance matrix
        var distances: [[Double]] = Array(repeating: Array(repeating: 0, count: n), count: n)
        for i in 0..<n {
            for j in 0..<n {
                distances[i][j] = locations[i].distance(to: locations[j])
            }
        }
        
        let allVisited = (1 << n) - 1
        var dp: [[Double?]] = Array(repeating: Array(repeating: nil, count: 1 << n), count: n)
        var parent: [[Int]] = Array(repeating: Array(repeating: -1, count: 1 << n), count: n)
        
        func tsp(_ current: Int, _ mask: Int) -> Double {
            if mask == allVisited {
                return distances[current][0] // Return to start
            }
            
            if let cached = dp[current][mask] {
                return cached
            }
            
            var minCost = Double.infinity
            var bestNext = -1
            
            for next in 0..<n {
                if (mask & (1 << next)) == 0 {
                    let newMask = mask | (1 << next)
                    let cost = distances[current][next] + tsp(next, newMask)
                    
                    if cost < minCost {
                        minCost = cost
                        bestNext = next
                    }
                }
            }
            
            dp[current][mask] = minCost
            parent[current][mask] = bestNext
            return minCost
        }
        
        _ = tsp(0, 1)
        
        // Reconstruct path
        var path: [Location] = [locations[0]]
        var current = 0
        var mask = 1
        
        while mask != allVisited {
            let next = parent[current][mask]
            if next == -1 { break }
            path.append(locations[next])
            mask |= (1 << next)
            current = next
        }
        
        path.append(locations[0]) // Return to start
        return path
    }
    
    /// DP solution for open path (tries all possible end points)
    private static func solveDPPath(locations: [Location]) -> [Location] {
        let n = locations.count
        
        // Create distance matrix
        var distances: [[Double]] = Array(repeating: Array(repeating: 0, count: n), count: n)
        for i in 0..<n {
            for j in 0..<n {
                distances[i][j] = locations[i].distance(to: locations[j])
            }
        }
        
        let allVisited = (1 << n) - 1
        // dp[current][mask] = minimum distance to visit all nodes in mask, ending at current
        var dp: [[Double]] = Array(repeating: Array(repeating: Double.infinity, count: 1 << n), count: n)
        var parent: [[Int]] = Array(repeating: Array(repeating: -1, count: 1 << n), count: n)
        
        // Initialize: starting at node 0
        dp[0][1] = 0
        
        // Fill DP table
        for mask in 1..<(1 << n) {
            for current in 0..<n {
                if (mask & (1 << current)) == 0 { continue } // current not in mask
                if dp[current][mask] == Double.infinity { continue }
                
                for next in 0..<n {
                    if (mask & (1 << next)) != 0 { continue } // next already visited
                    
                    let newMask = mask | (1 << next)
                    let newDist = dp[current][mask] + distances[current][next]
                    
                    if newDist < dp[next][newMask] {
                        dp[next][newMask] = newDist
                        parent[next][newMask] = current
                    }
                }
            }
        }
        
        // Find best ending node
        var bestEnd = 0
        var bestDist = dp[0][allVisited]
        for i in 1..<n {
            if dp[i][allVisited] < bestDist {
                bestDist = dp[i][allVisited]
                bestEnd = i
            }
        }
        
        // Reconstruct path backwards
        var path: [Location] = []
        var current = bestEnd
        var mask = allVisited
        
        while mask != 0 {
            path.insert(locations[current], at: 0)
            let prev = parent[current][mask]
            mask ^= (1 << current)
            if prev == -1 { break }
            current = prev
        }
        
        return path
    }
}
