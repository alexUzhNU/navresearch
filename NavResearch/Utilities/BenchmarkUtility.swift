//
//  BenchmarkUtility.swift
//  NavResearch
//
//  Created by Alex Gav on 04.12.2025.
//

import Foundation
import CoreLocation

struct BenchmarkResult {
    let times: [TimeInterval]
    let iterations: Int
    
    var average: TimeInterval {
        guard !times.isEmpty else { return 0 }
        return times.reduce(0, +) / Double(times.count)
    }
    
    var minimum: TimeInterval {
        times.min() ?? 0
    }
    
    var maximum: TimeInterval {
        times.max() ?? 0
    }
    
    var standardDeviation: TimeInterval {
        guard times.count > 1 else { return 0 }
        let avg = average
        let squaredDiffs = times.map { pow($0 - avg, 2) }
        let variance = squaredDiffs.reduce(0, +) / Double(times.count - 1)
        return sqrt(variance)
    }
    
    var coefficientOfVariation: Double {
        guard average > 0 else { return 0 }
        return (standardDeviation / average) * 100 // as percentage
    }
    
    // MARK: - Formatted Strings
    
    var formattedAverage: String {
        formatTime(average)
    }
    
    var formattedMinimum: String {
        formatTime(minimum)
    }
    
    var formattedMaximum: String {
        formatTime(maximum)
    }
    
    var formattedStandardDeviation: String {
        formatTime(standardDeviation)
    }
    
    var formattedRange: String {
        "\(formattedMinimum) - \(formattedMaximum)"
    }
    
    var formattedCoefficientOfVariation: String {
        String(format: "%.1f%%", coefficientOfVariation)
    }
    
    private func formatTime(_ time: TimeInterval) -> String {
        if time < 0.001 {
            return String(format: "%.1f µs", time * 1_000_000)
        } else if time < 1.0 {
            return String(format: "%.2f ms", time * 1000)
        } else {
            return String(format: "%.2f s", time)
        }
    }
}

/// Utility class for benchmarking algorithm performance
class BenchmarkUtility {
    
    /// Available iteration counts for benchmarking
    static let availableIterations = [10, 20, 50]
    
    /// Benchmark a TSP algorithm with proper isolation
    /// Each iteration creates fresh data to avoid caching issues
    static func benchmarkTSP(
        algorithm: AlgorithmType,
        locations: [Location],
        iterations: Int
    ) -> (orderedLocations: [Location], benchmark: BenchmarkResult) {
        var times: [TimeInterval] = []
        times.reserveCapacity(iterations)
        var finalResult: [Location] = locations
        
        // Warm-up run (not counted) - helps stabilize measurements
        _ = runAlgorithmOnce(algorithm: algorithm, locations: locations)
        
        // Small delay to let system stabilize
        Thread.sleep(forTimeInterval: 0.001)
        
        for i in 0..<iterations {
            // Create a fresh copy of locations for each run to avoid any caching
            let freshLocations = locations.map { location in
                Location(
                    latitude: location.coordinate.latitude,
                    longitude: location.coordinate.longitude,
                    name: location.name,
                    address: location.address
                )
            }
            
            // Force a tiny delay between iterations to reduce interference
            if i > 0 {
                Thread.sleep(forTimeInterval: 0.0001)
            }
            
            // Measure this iteration
            let start = CFAbsoluteTimeGetCurrent()
            let result = runAlgorithmOnce(algorithm: algorithm, locations: freshLocations)
            let elapsed = CFAbsoluteTimeGetCurrent() - start
            
            times.append(elapsed)
            
            // Keep the last result
            if i == iterations - 1 {
                finalResult = result
            }
        }
        
        // Remove outliers (top and bottom 10% if we have enough samples)
        let cleanedTimes = removeOutliers(times)
        
        let benchmark = BenchmarkResult(times: cleanedTimes, iterations: iterations)
        return (finalResult, benchmark)
    }
    
    private static func runAlgorithmOnce(algorithm: AlgorithmType, locations: [Location]) -> [Location] {
        switch algorithm {
        case .tspCustom:
            return TSPSolver.solve2Opt(locations: locations)
        case .tsp3Opt:
            return ThreeOptTSPSolver.findOptimalRoute(locations: locations)
        case .tspLibrary:
            return TSPSolver.solveDynamicProgramming(locations: locations)
        case .greedyNearest:
            return GreedySolver.findOptimalRoute(locations: locations)
        default:
            return locations
        }
    }
    
    private static func removeOutliers(_ times: [TimeInterval]) -> [TimeInterval] {
        guard times.count >= 5 else { return times }
        
        let avg = times.reduce(0, +) / Double(times.count)
        let squaredDiffs = times.map { pow($0 - avg, 2) }
        let variance = squaredDiffs.reduce(0, +) / Double(times.count - 1)
        let stdDev = sqrt(variance)
        
        let lowerBound = avg - 2 * stdDev
        let upperBound = avg + 2 * stdDev
        
        let filtered = times.filter { $0 >= lowerBound && $0 <= upperBound }
        
        // Only use filtered if we didn't remove too many samples
        if filtered.count >= times.count / 2 {
            return filtered
        }
        return times
    }
    
    static func measureOnce(block: () -> Void) -> TimeInterval {
        let start = CFAbsoluteTimeGetCurrent()
        block()
        return CFAbsoluteTimeGetCurrent() - start
    }
}

struct BenchmarkedRoute {
    let route: Route
    let algorithmBenchmark: BenchmarkResult?
    
    var hasBenchmarkData: Bool {
        algorithmBenchmark != nil
    }
}
