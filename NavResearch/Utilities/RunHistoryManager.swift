//
//  RunHistoryManager.swift
//  NavResearch
//
//  Created by Alex Gav on 05.12.2025.
//

import Foundation
import SwiftUI
import Combine

/// Manages persistent storage of run history
class RunHistoryManager: ObservableObject {
    static let shared = RunHistoryManager()
    
    @Published var sessions: [RunSession] = []
    
    private let storageKey = "NavResearch_RunHistory"
    private let maxSessions = 100 // Keep last 100 runs
    
    private init() {
        loadHistory()
    }
    
    // MARK: - Public Methods
    
    /// Add a new run session
    func addSession(_ session: RunSession) {
        sessions.insert(session, at: 0)
        
        // Trim old sessions if needed
        if sessions.count > maxSessions {
            sessions = Array(sessions.prefix(maxSessions))
        }
        
        saveHistory()
    }
    
    /// Create and add a comparison run
    func saveComparisonRun(
        mapProvider: MapProvider,
        locationSetName: String,
        locationCount: Int,
        isBenchmarkMode: Bool,
        benchmarkIterations: Int?,
        route1: Route,
        route2: Route,
        benchmark1: BenchmarkResult?,
        benchmark2: BenchmarkResult?
    ) {
        let result1 = AlgorithmRunResult(
            algorithmType: route1.algorithmUsed.rawValue,
            algorithmShortName: route1.algorithmUsed.shortName,
            totalDistance: route1.totalDistance,
            estimatedTime: route1.estimatedTime,
            algorithmTime: route1.algorithmTime,
            apiTime: route1.apiTime,
            waypointCount: route1.waypoints.count,
            waypointNames: route1.waypoints.map { $0.name },
            benchmark: benchmark1
        )
        
        let result2 = AlgorithmRunResult(
            algorithmType: route2.algorithmUsed.rawValue,
            algorithmShortName: route2.algorithmUsed.shortName,
            totalDistance: route2.totalDistance,
            estimatedTime: route2.estimatedTime,
            algorithmTime: route2.algorithmTime,
            apiTime: route2.apiTime,
            waypointCount: route2.waypoints.count,
            waypointNames: route2.waypoints.map { $0.name },
            benchmark: benchmark2
        )
        
        let distanceDiff = abs(route1.totalDistance - route2.totalDistance)
        let distancePercent = (distanceDiff / max(route1.totalDistance, route2.totalDistance)) * 100
        
        var winner: String? = nil
        if route1.totalDistance < route2.totalDistance {
            winner = route1.algorithmUsed.shortName
        } else if route2.totalDistance < route1.totalDistance {
            winner = route2.algorithmUsed.shortName
        }
        
        let session = RunSession(
            runType: .comparison,
            mapProvider: mapProvider.rawValue,
            locationSetName: locationSetName,
            locationCount: locationCount,
            isBenchmarkMode: isBenchmarkMode,
            benchmarkIterations: benchmarkIterations,
            results: [result1, result2],
            distanceDifference: distanceDiff,
            distanceDifferencePercent: distancePercent,
            winner: winner
        )
        
        addSession(session)
    }
    
    /// Create and add a test lab run
    func saveTestLabRun(
        mapProvider: MapProvider,
        locationSetName: String,
        locationCount: Int,
        isBenchmarkMode: Bool,
        benchmarkIterations: Int?,
        route: Route,
        benchmark: BenchmarkResult?
    ) {
        let result = AlgorithmRunResult(
            algorithmType: route.algorithmUsed.rawValue,
            algorithmShortName: route.algorithmUsed.shortName,
            totalDistance: route.totalDistance,
            estimatedTime: route.estimatedTime,
            algorithmTime: route.algorithmTime,
            apiTime: route.apiTime,
            waypointCount: route.waypoints.count,
            waypointNames: route.waypoints.map { $0.name },
            benchmark: benchmark
        )
        
        let session = RunSession(
            runType: .testLab,
            mapProvider: mapProvider.rawValue,
            locationSetName: locationSetName,
            locationCount: locationCount,
            isBenchmarkMode: isBenchmarkMode,
            benchmarkIterations: benchmarkIterations,
            results: [result]
        )
        
        addSession(session)
    }
    
    /// Clear all history
    func clearHistory() {
        sessions.removeAll()
        saveHistory()
    }
    
    /// Delete specific session
    func deleteSession(_ session: RunSession) {
        sessions.removeAll { $0.id == session.id }
        saveHistory()
    }
    
    /// Export all history as formatted text
    func exportAsText() -> String {
        var output = "NavResearch Run History\n"
        output += "========================\n"
        output += "Exported: \(Date().formatted())\n"
        output += "Total Runs: \(sessions.count)\n\n"
        
        for (index, session) in sessions.enumerated() {
            output += "--- Run #\(index + 1) ---\n"
            output += formatSession(session)
            output += "\n"
        }
        
        return output
    }
    
    /// Format a single session for display/export
    func formatSession(_ session: RunSession) -> String {
        var output = ""
        output += "Type: \(session.runType.rawValue)\n"
        output += "Time: \(session.formattedTimestamp)\n"
        output += "Map Provider: \(session.mapProvider)\n"
        output += "Location Set: \(session.locationSetName) (\(session.locationCount) locations)\n"
        
        if session.isBenchmarkMode, let iterations = session.benchmarkIterations {
            output += "Benchmark Mode: \(iterations) iterations\n"
        }
        
        output += "\nResults:\n"
        
        for result in session.results {
            output += "  Algorithm: \(result.algorithmType)\n"
            output += "    Distance: \(result.formattedDistance)\n"
            output += "    Travel Time: \(String(format: "%.1f", result.estimatedTime))s\n"
            output += "    Algorithm Time: \(result.formattedAlgorithmTime)\n"
            output += "    API Time: \(result.formattedApiTime)\n"
            output += "    Total Time: \(result.formattedTotalTime)\n"
            
            if result.hasBenchmark {
                output += "    Benchmark:\n"
                output += "      Iterations: \(result.benchmarkIterations ?? 0)\n"
                output += "      Std Dev: \(formatTime(result.benchmarkStdDev ?? 0))\n"
                output += "      Range: \(formatTime(result.benchmarkMin ?? 0)) - \(formatTime(result.benchmarkMax ?? 0))\n"
                output += "      CV: \(String(format: "%.1f", result.benchmarkCV ?? 0))%\n"
            }
        }
        
        if session.runType == .comparison {
            if let diff = session.distanceDifference, let percent = session.distanceDifferencePercent {
                output += "\nComparison:\n"
                output += "  Distance Difference: \(formatDistance(diff)) (\(String(format: "%.1f", percent))%)\n"
                if let winner = session.winner {
                    output += "  Winner: \(winner)\n"
                } else {
                    output += "  Winner: Tie\n"
                }
            }
        }
        
        return output
    }
    
    // MARK: - Private Methods
    
    private func loadHistory() {
        guard let data = UserDefaults.standard.data(forKey: storageKey) else { return }
        
        do {
            let decoder = JSONDecoder()
            sessions = try decoder.decode([RunSession].self, from: data)
        } catch {
            print("Failed to load run history: \(error)")
            sessions = []
        }
    }
    
    private func saveHistory() {
        do {
            let encoder = JSONEncoder()
            let data = try encoder.encode(sessions)
            UserDefaults.standard.set(data, forKey: storageKey)
        } catch {
            print("Failed to save run history: \(error)")
        }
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
    
    private func formatDistance(_ meters: Double) -> String {
        if meters >= 1000 {
            return String(format: "%.1f km", meters / 1000)
        } else {
            return String(format: "%.0f m", meters)
        }
    }
}
