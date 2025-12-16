//
//  AlgorithmsView.swift
//  NavResearch
//
//  Created by Alex Gav on 01.11.2025.
//


import SwiftUI

struct AlgorithmsView: View {
    @State private var selectedAlgorithm: AlgorithmType = .tspCustom
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    // Algorithm Selector
                    Picker("Select Algorithm", selection: $selectedAlgorithm) {
                        ForEach(AlgorithmType.allCases, id: \.self) { algorithm in
                            Text(algorithm.rawValue).tag(algorithm)
                        }
                    }
                    .pickerStyle(.menu)
                    .padding(.horizontal)
                    
                    // Algorithm Details
                    GroupBox {
                        VStack(alignment: .leading, spacing: 15) {
                            Label(selectedAlgorithm.rawValue, systemImage: "function")
                                .font(.headline)
                                .foregroundStyle(.blue)
                            
                            Text(selectedAlgorithm.description)
                                .font(.body)
                                .foregroundStyle(.secondary)
                            
                            Divider()
                            
                            algorithmDetails
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .padding(.horizontal)
                    
                    // Performance Characteristics
                    GroupBox {
                        VStack(alignment: .leading, spacing: 12) {
                            Label("Performance Characteristics", systemImage: "speedometer")
                                .font(.headline)
                                .foregroundStyle(.orange)
                            
                            performanceCharacteristics
                        }
                    }
                    .padding(.horizontal)
                    
                    // Use Cases
                    GroupBox {
                        VStack(alignment: .leading, spacing: 12) {
                            Label("Best Use Cases", systemImage: "lightbulb.fill")
                                .font(.headline)
                                .foregroundStyle(.green)
                            
                            useCases
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .padding(.horizontal)
                    
                    // Implementation Notes
                    GroupBox {
                        VStack(alignment: .leading, spacing: 12) {
                            Label("Implementation Notes", systemImage: "doc.text.fill")
                                .font(.headline)
                                .foregroundStyle(.purple)
                            
                            implementationNotes
                        }
                    }
                    .padding(.horizontal)
                    
                    Spacer(minLength: 20)
                }
            }
            .navigationTitle("Algorithms")
            .animation(.easeInOut, value: selectedAlgorithm)
        }
    }
    
    @ViewBuilder
    private var algorithmDetails: some View {
        switch selectedAlgorithm {
        case .tspCustom, .tspLibrary, .tsp3Opt:
            VStack(alignment: .leading, spacing: 10) {
                Text("Traveling Salesman Problem (TSP)")
                    .font(.subheadline)
                    .fontWeight(.semibold)
                
                Text("Finds the shortest possible route that visits each location exactly once and returns to the starting point.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                
                if selectedAlgorithm == .tspCustom {
                    Text("2-Opt Implementation:")
                        .font(.caption)
                        .fontWeight(.medium)
                        .padding(.top, 5)
                    
                    Text("• Nearest Neighbor heuristic for initial solution")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text("• 2-opt improvement for optimization")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text("• Good balance of speed and quality (~95% optimal)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                } else if selectedAlgorithm == .tsp3Opt {
                    Text("3-Opt Implementation:")
                        .font(.caption)
                        .fontWeight(.medium)
                        .padding(.top, 5)
                    
                    Text("• Nearest Neighbor + 2-opt + 3-opt optimization")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text("• Considers all 8 reconnection options for 3 edges")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text("• Higher quality routes than 2-opt (~98% optimal)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text("• Best for 15-40 locations")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                } else {
                    Text("Dynamic Programming Implementation:")
                        .font(.caption)
                        .fontWeight(.medium)
                        .padding(.top, 5)
                    
                    Text("• Guarantees optimal solution")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text("• Held-Karp algorithm with memoization")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text("• Limited to ≤15 locations (exponential complexity)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            
        case .greedyNearest:
            VStack(alignment: .leading, spacing: 10) {
                Text("Greedy Nearest Neighbor")
                    .font(.subheadline)
                    .fontWeight(.semibold)
                
                Text("Simple greedy algorithm that always visits the closest unvisited location next.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                
                Text("Features:")
                    .font(.caption)
                    .fontWeight(.medium)
                    .padding(.top, 5)
                
                Text("• Fastest algorithm (O(n²))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text("• No optimization phase")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text("• Routes typically ~80% of optimal")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text("• Good for quick estimates or real-time applications")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            
        case .appleDefault:
            VStack(alignment: .leading, spacing: 10) {
                Text("Apple Maps Default Routing")
                    .font(.subheadline)
                    .fontWeight(.semibold)
                
                Text("Uses Apple's proprietary routing algorithm with real-time traffic data.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                
                Text("Features:")
                    .font(.caption)
                    .fontWeight(.medium)
                    .padding(.top, 5)
                
                Text("• Real-time traffic consideration")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text("• Turn-by-turn navigation")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text("• Alternative route suggestions")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            
        case .googleDefault:
            VStack(alignment: .leading, spacing: 10) {
                Text("Google Maps Default Routing")
                    .font(.subheadline)
                    .fontWeight(.semibold)
                
                Text("Uses Google's advanced routing algorithm with extensive traffic and road data.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                
                Text("Features:")
                    .font(.caption)
                    .fontWeight(.medium)
                    .padding(.top, 5)
                
                Text("• Waypoint optimization")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text("• Real-time traffic and incidents")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text("• Multi-modal routing options")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }
    
    @ViewBuilder
    private var performanceCharacteristics: some View {
        switch selectedAlgorithm {
        case .tspCustom:
            MetricRow(label: "Time Complexity", value: "O(n²)")
            MetricRow(label: "Space Complexity", value: "O(n)")
            MetricRow(label: "Optimization Level", value: "Good (~95%)")
            MetricRow(label: "Best for", value: "5-30 locations")
            
        case .tsp3Opt:
            MetricRow(label: "Time Complexity", value: "O(n³)")
            MetricRow(label: "Space Complexity", value: "O(n²)")
            MetricRow(label: "Optimization Level", value: "Very Good (~98%)")
            MetricRow(label: "Best for", value: "15-40 locations")
            
        case .tspLibrary:
            MetricRow(label: "Time Complexity", value: "O(n²2ⁿ)")
            MetricRow(label: "Space Complexity", value: "O(n2ⁿ)")
            MetricRow(label: "Optimization Level", value: "Optimal (100%)")
            MetricRow(label: "Best for", value: "≤15 locations")
            
        case .greedyNearest:
            MetricRow(label: "Time Complexity", value: "O(n²)")
            MetricRow(label: "Space Complexity", value: "O(n)")
            MetricRow(label: "Optimization Level", value: "Basic (~80%)")
            MetricRow(label: "Best for", value: "Quick estimates")
            
        case .appleDefault, .googleDefault:
            MetricRow(label: "Time Complexity", value: "Proprietary")
            MetricRow(label: "Space Complexity", value: "Cloud-based")
            MetricRow(label: "Optimization Level", value: "Real-world")
            MetricRow(label: "Best for", value: "Actual navigation")
        }
    }
    
    @ViewBuilder
    private var useCases: some View {
        switch selectedAlgorithm {
        case .tspCustom, .tspLibrary, .tsp3Opt:
            Text("• Delivery route optimization")
                .font(.caption)
            Text("• Sales territory planning")
                .font(.caption)
            Text("• Circuit board drilling")
                .font(.caption)
            Text("• Tourism route planning")
                .font(.caption)
            
        case .greedyNearest:
            Text("• Real-time route suggestions")
                .font(.caption)
            Text("• Quick distance estimates")
                .font(.caption)
            Text("• Initial solution for other algorithms")
                .font(.caption)
            Text("• Low-latency applications")
                .font(.caption)
            
        case .appleDefault:
            Text("• iOS navigation apps")
                .font(.caption)
            Text("• CarPlay integration")
                .font(.caption)
            Text("• Walking directions")
                .font(.caption)
            Text("• Transit routing")
                .font(.caption)
            
        case .googleDefault:
            Text("• Multi-stop delivery")
                .font(.caption)
            Text("• Traffic-aware routing")
                .font(.caption)
            Text("• Business logistics")
                .font(.caption)
            Text("• Street View integration")
                .font(.caption)
        }
    }
    
    @ViewBuilder
    private var implementationNotes: some View {
        switch selectedAlgorithm {
        case .tspCustom:
            Text("This implementation uses Nearest Neighbor to generate an initial tour, then applies 2-opt local search to improve it. 2-opt tries swapping pairs of edges to find shorter routes.")
                .font(.caption)
                .foregroundStyle(.secondary)
            
        case .tsp3Opt:
            Text("3-opt extends 2-opt by removing 3 edges and trying all 8 possible reconnections. It runs after 2-opt to find improvements that require changing 3 edges simultaneously. Uses distance matrix caching for performance.")
                .font(.caption)
                .foregroundStyle(.secondary)
            
        case .tspLibrary:
            Text("Implements the Held-Karp dynamic programming algorithm with bitmask memoization. Guarantees optimal solution but has O(n²·2ⁿ) complexity, limiting practical use to ~15 locations.")
                .font(.caption)
                .foregroundStyle(.secondary)
            
        case .greedyNearest:
            Text("Simple greedy algorithm: start at first location, always move to the nearest unvisited location. Very fast but produces suboptimal routes (~80% of optimal on average).")
                .font(.caption)
                .foregroundStyle(.secondary)
            
        case .appleDefault:
            Text("Requires valid Apple Developer account and MapKit entitlements. Uses Apple's servers for route calculation with real-time traffic data.")
                .font(.caption)
                .foregroundStyle(.secondary)
            
        case .googleDefault:
            Text("Requires Google Maps API key with Directions API enabled. Supports server-side waypoint optimization. Usage is subject to Google's pricing and quotas.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }
}

struct MetricRow: View {
    let label: String
    let value: String
    
    var body: some View {
        HStack {
            Text(label + ":")
                .font(.caption)
                .foregroundStyle(.secondary)
            
            Spacer()
            
            Text(value)
                .font(.caption)
                .fontWeight(.medium)
                .foregroundStyle(.primary)
        }
    }
}

#Preview {
    AlgorithmsView()
}
