//
//  RunResult.swift
//  NavResearch
//
//  Created by Alex Gav on 05.12.2025.
//

import Foundation

/// Represents a single algorithm run result
struct AlgorithmRunResult: Identifiable, Codable {
    let id: UUID
    let algorithmType: String
    let algorithmShortName: String
    let totalDistance: Double
    let estimatedTime: TimeInterval
    let algorithmTime: TimeInterval
    let apiTime: TimeInterval
    let waypointCount: Int
    let waypointNames: [String]
    
    // Benchmark data (optional)
    let benchmarkIterations: Int?
    let benchmarkAverage: TimeInterval?
    let benchmarkStdDev: TimeInterval?
    let benchmarkMin: TimeInterval?
    let benchmarkMax: TimeInterval?
    let benchmarkCV: Double?
    
    init(
        algorithmType: String,
        algorithmShortName: String,
        totalDistance: Double,
        estimatedTime: TimeInterval,
        algorithmTime: TimeInterval,
        apiTime: TimeInterval,
        waypointCount: Int,
        waypointNames: [String],
        benchmark: BenchmarkResult? = nil
    ) {
        self.id = UUID()
        self.algorithmType = algorithmType
        self.algorithmShortName = algorithmShortName
        self.totalDistance = totalDistance
        self.estimatedTime = estimatedTime
        self.algorithmTime = algorithmTime
        self.apiTime = apiTime
        self.waypointCount = waypointCount
        self.waypointNames = waypointNames
        
        if let bench = benchmark {
            self.benchmarkIterations = bench.iterations
            self.benchmarkAverage = bench.average
            self.benchmarkStdDev = bench.standardDeviation
            self.benchmarkMin = bench.minimum
            self.benchmarkMax = bench.maximum
            self.benchmarkCV = bench.coefficientOfVariation
        } else {
            self.benchmarkIterations = nil
            self.benchmarkAverage = nil
            self.benchmarkStdDev = nil
            self.benchmarkMin = nil
            self.benchmarkMax = nil
            self.benchmarkCV = nil
        }
    }
    
    var hasBenchmark: Bool {
        benchmarkIterations != nil
    }
    
    var formattedDistance: String {
        if totalDistance >= 1000 {
            return String(format: "%.1f km", totalDistance / 1000)
        } else {
            return String(format: "%.0f m", totalDistance)
        }
    }
    
    var formattedAlgorithmTime: String {
        formatTime(algorithmTime)
    }
    
    var formattedApiTime: String {
        formatTime(apiTime)
    }
    
    var formattedTotalTime: String {
        formatTime(algorithmTime + apiTime)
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

/// Types of runs
enum RunType: String, Codable {
    case comparison = "Comparison"
    case testLab = "Test Lab"
    case singleRun = "Single Run"
}

/// Represents a complete run session (can contain 1 or 2 algorithm results)
struct RunSession: Identifiable, Codable {
    let id: UUID
    let timestamp: Date
    let runType: RunType
    let mapProvider: String
    let locationSetName: String
    let locationCount: Int
    let isBenchmarkMode: Bool
    let benchmarkIterations: Int?
    let results: [AlgorithmRunResult]
    
    // Comparison-specific data
    let distanceDifference: Double?
    let distanceDifferencePercent: Double?
    let winner: String?
    
    init(
        runType: RunType,
        mapProvider: String,
        locationSetName: String,
        locationCount: Int,
        isBenchmarkMode: Bool,
        benchmarkIterations: Int?,
        results: [AlgorithmRunResult],
        distanceDifference: Double? = nil,
        distanceDifferencePercent: Double? = nil,
        winner: String? = nil
    ) {
        self.id = UUID()
        self.timestamp = Date()
        self.runType = runType
        self.mapProvider = mapProvider
        self.locationSetName = locationSetName
        self.locationCount = locationCount
        self.isBenchmarkMode = isBenchmarkMode
        self.benchmarkIterations = benchmarkIterations
        self.results = results
        self.distanceDifference = distanceDifference
        self.distanceDifferencePercent = distanceDifferencePercent
        self.winner = winner
    }
    
    var formattedTimestamp: String {
        let formatter = DateFormatter()
        formatter.dateStyle = .short
        formatter.timeStyle = .medium
        return formatter.string(from: timestamp)
    }
    
    var shortTimestamp: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MM/dd HH:mm"
        return formatter.string(from: timestamp)
    }
    
    var algorithmsSummary: String {
        results.map { $0.algorithmShortName }.joined(separator: " vs ")
    }
}
