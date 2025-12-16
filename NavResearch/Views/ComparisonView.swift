//
//  ComparisonView.swift
//  NavResearch
//
//  Created by Alex Gav on 28.10.2025.
//


import SwiftUI
import MapKit
import GoogleMaps

enum LocationSet: String, CaseIterable {
    case bayArea = "Bay Area"
    case extended = "Extended"
    case large = "Large"
    case sfLandmarks = "SF Landmarks"
    case delivery = "Delivery"
    case clustered = "Clustered"
    case newYork = "NYC"
    
    var locations: [Location] {
        switch self {
        case .bayArea: return Location.sampleLocations
        case .extended: return Location.extendedBayAreaLocations
        case .large: return Location.largeBayAreaLocations
        case .sfLandmarks: return Location.sfLandmarks
        case .delivery: return Location.deliveryRoute
        case .clustered: return Location.clusteredLocations
        case .newYork: return Location.newYorkLocations
        }
    }
    
    var count: Int {
        locations.count
    }
}

struct ComparisonView: View {
    @ObservedObject var appleMapsProvider: AppleMapsProvider
    @ObservedObject var googleMapsProvider: GoogleMapsProvider
    
    @State private var selectedLocations: [Location] = []
    @State private var selectedLocationSet: LocationSet = .bayArea
    @State private var algorithm1: AlgorithmType = .tspCustom
    @State private var algorithm2: AlgorithmType = .greedyNearest
    @State private var mapProvider: MapProvider = .apple
    
    var currentLocationSet: [Location] {
        selectedLocationSet.locations
    }
    
    @State private var route1: Route?
    @State private var route2: Route?
    @State private var benchmark1: BenchmarkResult?
    @State private var benchmark2: BenchmarkResult?
    @State private var isCalculating = false
    @State private var showResults = false
    @State private var currentStatus = ""
    
    // Benchmark settings
    @State private var enableBenchmark = false
    @State private var benchmarkIterations = 10
    
    @State private var appleRegion = MKCoordinateRegion(
        center: CLLocationCoordinate2D(latitude: 37.5, longitude: -122.2),
        span: MKCoordinateSpan(latitudeDelta: 0.5, longitudeDelta: 0.5)
    )
    
    @State private var googleCamera = GMSCameraPosition.camera(
        withLatitude: 37.5,
        longitude: -122.2,
        zoom: 10
    )
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    // Location Selection
                    GroupBox {
                        VStack(alignment: .leading, spacing: 12) {
                            Label("Test Locations", systemImage: "mappin.circle.fill")
                                .font(.headline)
                                .foregroundStyle(.blue)
                            
                            // Location set picker
                            HStack {
                                Text("Location Set:")
                                    .font(.subheadline)
                                
                                Picker("Location Set", selection: $selectedLocationSet) {
                                    Text("Bay Area (8)").tag(LocationSet.bayArea)
                                    Text("Extended Bay Area (15)").tag(LocationSet.extended)
                                    Text("Large Bay Area (20)").tag(LocationSet.large)
                                    Text("SF Landmarks (10)").tag(LocationSet.sfLandmarks)
                                    Text("Delivery Route (12)").tag(LocationSet.delivery)
                                    Text("Clustered (11)").tag(LocationSet.clustered)
                                    Text("NYC (26)").tag(LocationSet.newYork)
                                }
                                .pickerStyle(.menu)
                                .onChange(of: selectedLocationSet) { _, _ in
                                    selectedLocations.removeAll()
                                }
                            }
                            
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 10) {
                                    ForEach(currentLocationSet) { location in
                                        LocationChip(
                                            location: location,
                                            isSelected: selectedLocations.contains(location),
                                            action: {
                                                toggleLocation(location)
                                            }
                                        )
                                    }
                                }
                            }
                            
                            HStack {
                                Text("\(selectedLocations.count) locations selected")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                
                                Spacer()
                                
                                Button("Select All") {
                                    selectedLocations = currentLocationSet
                                }
                                .font(.caption)
                                
                                Button("Clear") {
                                    selectedLocations.removeAll()
                                }
                                .font(.caption)
                            }
                        }
                    }
                    .padding(.horizontal)
                    
                    // Algorithm Selection
                    GroupBox {
                        VStack(alignment: .leading, spacing: 12) {
                            Label("Algorithm Configuration", systemImage: "function")
                                .font(.headline)
                                .foregroundStyle(.orange)
                            
                            VStack(spacing: 10) {
                                HStack {
                                    Text("Algorithm 1:")
                                    Spacer()
                                    Picker("Algorithm 1", selection: $algorithm1) {
                                        ForEach(AlgorithmType.allCases, id: \.self) { alg in
                                            Text(alg.rawValue).tag(alg)
                                        }
                                    }
                                    .pickerStyle(.menu)
                                }
                                
                                HStack {
                                    Text("Algorithm 2:")
                                    Spacer()
                                    Picker("Algorithm 2", selection: $algorithm2) {
                                        ForEach(AlgorithmType.allCases, id: \.self) { alg in
                                            Text(alg.rawValue).tag(alg)
                                        }
                                    }
                                    .pickerStyle(.menu)
                                }
                                
                                HStack {
                                    Text("Map Provider:")
                                        .frame(width: 80, alignment: .leading)
                                    Picker("Map Provider", selection: $mapProvider) {
                                        ForEach(MapProvider.allCases, id: \.self) { provider in
                                            Text(provider.rawValue).tag(provider)
                                        }
                                    }
                                    .pickerStyle(.segmented)
                                }
                            }
                            
                            Divider()
                            
                            // Benchmark Settings
                            VStack(alignment: .leading, spacing: 10) {
                                Toggle(isOn: $enableBenchmark) {
                                    HStack {
                                        Image(systemName: "speedometer")
                                            .foregroundStyle(.orange)
                                        Text("Benchmark Mode")
                                            .font(.subheadline)
                                    }
                                }
                                
                                if enableBenchmark {
                                    VStack(alignment: .leading, spacing: 8) {
                                        Text("Run algorithms multiple times to get accurate timing with standard deviation")
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                        
                                        HStack {
                                            Text("Iterations:")
                                                .font(.caption)
                                            
                                            Picker("Iterations", selection: $benchmarkIterations) {
                                                ForEach(BenchmarkUtility.availableIterations, id: \.self) { count in
                                                    Text("\(count)").tag(count)
                                                }
                                            }
                                            .pickerStyle(.segmented)
                                        }
                                    }
                                    .padding(.leading, 28)
                                }
                            }
                        }
                    }
                    .padding(.horizontal)
                    
                    // Compare Button
                    VStack(spacing: 8) {
                        // Rate limit info for Apple Maps
                        if mapProvider == .apple {
                            let remaining = appleMapsProvider.getRemainingRequests()
                            let needed = (selectedLocations.count - 1) * 2 // segments × 2 algorithms
                            
                            if remaining < needed {
                                HStack {
                                    Image(systemName: "clock.arrow.circlepath")
                                        .foregroundStyle(.orange)
                                    Text("Will auto-wait for rate limit (\(remaining)/\(needed) requests available)")
                                        .font(.caption)
                                }
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(RoundedRectangle(cornerRadius: 8).fill(Color.orange.opacity(0.15)))
                            }
                        }
                        
                        Button(action: runComparison) {
                            if isCalculating {
                                HStack {
                                    ProgressView()
                                        .progressViewStyle(CircularProgressViewStyle())
                                        .scaleEffect(0.8)
                                    Text(currentStatus)
                                        .font(.caption)
                                }
                            } else {
                                Label(enableBenchmark ? "Compare with Benchmark" : "Compare Algorithms", systemImage: enableBenchmark ? "speedometer" : "arrow.triangle.2.circlepath")
                            }
                        }
                        .buttonStyle(.borderedProminent)
                        .disabled(selectedLocations.count < 3 || isCalculating)
                        
                        if enableBenchmark && !isCalculating {
                            Text("Algorithms run sequentially for accurate measurement")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.horizontal)
                    
                    // Results
                    if showResults, let route1 = route1, let route2 = route2 {
                        ComparisonResultsView(
                            route1: route1,
                            route2: route2,
                            benchmark1: benchmark1,
                            benchmark2: benchmark2,
                            mapProvider: mapProvider
                        )
                        
                        // Map Views
                        GroupBox {
                            VStack(alignment: .leading, spacing: 12) {
                                Label("Visual Comparison", systemImage: "map")
                                    .font(.headline)
                                    .foregroundStyle(.green)
                                
                                if mapProvider == .apple {
                                    VStack(spacing: 10) {
                                        VStack(alignment: .leading) {
                                            Text(route1.algorithmUsed.rawValue)
                                                .font(.caption)
                                                .foregroundStyle(.secondary)
                                            
                                            AppleMapView(
                                                routes: route1.mkRoutes,
                                                locations: route1.waypoints,
                                                region: $appleRegion
                                            )
                                            .frame(height: 200)
                                            .clipShape(RoundedRectangle(cornerRadius: 10))
                                        }
                                        
                                        VStack(alignment: .leading) {
                                            Text(route2.algorithmUsed.rawValue)
                                                .font(.caption)
                                                .foregroundStyle(.secondary)
                                            
                                            AppleMapView(
                                                routes: route2.mkRoutes,
                                                locations: route2.waypoints,
                                                region: $appleRegion
                                            )
                                            .frame(height: 200)
                                            .clipShape(RoundedRectangle(cornerRadius: 10))
                                        }
                                    }
                                } else {
                                    VStack(spacing: 10) {
                                        VStack(alignment: .leading) {
                                            Text(route1.algorithmUsed.rawValue)
                                                .font(.caption)
                                                .foregroundStyle(.secondary)
                                            
                                            GoogleMapView(
                                                routes: route1.gmsPaths,
                                                locations: route1.waypoints,
                                                camera: $googleCamera
                                            )
                                            .frame(height: 200)
                                            .clipShape(RoundedRectangle(cornerRadius: 10))
                                        }
                                        
                                        VStack(alignment: .leading) {
                                            Text(route2.algorithmUsed.rawValue)
                                                .font(.caption)
                                                .foregroundStyle(.secondary)
                                            
                                            GoogleMapView(
                                                routes: route2.gmsPaths,
                                                locations: route2.waypoints,
                                                camera: $googleCamera
                                            )
                                            .frame(height: 200)
                                            .clipShape(RoundedRectangle(cornerRadius: 10))
                                        }
                                    }
                                }
                            }
                        }
                        .padding(.horizontal)
                    }
                    
                    Spacer(minLength: 20)
                }
            }
            .navigationTitle("Compare Algorithms")
        }
    }
    
    private func toggleLocation(_ location: Location) {
        if selectedLocations.contains(location) {
            selectedLocations.removeAll { $0 == location }
        } else {
            selectedLocations.append(location)
        }
    }
    
    private func runComparison() {
        guard selectedLocations.count >= 3 else { return }
        
        isCalculating = true
        showResults = false
        currentStatus = "Preparing..."
        
        // Clear previous results
        route1 = nil
        route2 = nil
        benchmark1 = nil
        benchmark2 = nil
        
        let iterations = enableBenchmark ? benchmarkIterations : nil
        
        Task {
            // ============================================
            // PHASE 1: Run algorithm computations (no API)
            // ============================================
            
            await MainActor.run {
                currentStatus = "⚙️ Computing \(algorithm1.shortName)..."
            }
            
            // Run algorithm 1 computation
            let (orderedLocations1, bench1) = runAlgorithmComputation(
                algorithm: algorithm1,
                locations: selectedLocations,
                iterations: iterations
            )
            
            await MainActor.run {
                benchmark1 = bench1
                currentStatus = "⚙️ Computing \(algorithm2.shortName)..."
            }
            
            // Small delay between algorithms for fair benchmarking
            try? await Task.sleep(nanoseconds: 100_000_000) // 100ms
            
            // Run algorithm 2 computation
            let (orderedLocations2, bench2) = runAlgorithmComputation(
                algorithm: algorithm2,
                locations: selectedLocations,
                iterations: iterations
            )
            
            await MainActor.run {
                benchmark2 = bench2
            }
            
            // ============================================
            // PHASE 2: Check rate limit before API calls
            // ============================================
            
            if mapProvider == .apple {
                let segmentsNeeded = (selectedLocations.count - 1) * 2
                let remaining = appleMapsProvider.getRemainingRequests()
                
                if remaining < segmentsNeeded {
                    let waitTime = appleMapsProvider.getSecondsUntilReset()
                    
                    // Show countdown
                    for secondsLeft in stride(from: waitTime, through: 1, by: -1) {
                        await MainActor.run {
                            currentStatus = "⏳ Rate limit - waiting \(secondsLeft)s..."
                        }
                        try? await Task.sleep(nanoseconds: 1_000_000_000) // 1 second
                    }
                    
                    // Final reset
                    await appleMapsProvider.waitForRateLimitReset()
                }
            }
            
            // ============================================
            // PHASE 3: Fetch routes via API (sequential)
            // ============================================
            
            await MainActor.run {
                currentStatus = "🗺️ Fetching \(algorithm1.shortName) route..."
            }
            
            // Get algorithm time from benchmark or compute fresh
            let alg1Time = bench1?.average ?? 0
            
            // Fetch route 1
            let fetchedRoute1: Route?
            if mapProvider == .apple {
                fetchedRoute1 = await appleMapsProvider.calculateOptimizedRoute(
                    locations: orderedLocations1,
                    algorithm: algorithm1,
                    algorithmTime: alg1Time,
                    benchmark: bench1
                )
            } else {
                fetchedRoute1 = await fetchGoogleRoute(
                    locations: orderedLocations1,
                    algorithm: algorithm1,
                    algorithmTime: alg1Time,
                    benchmark: bench1
                )
            }
            
            await MainActor.run {
                route1 = fetchedRoute1
            }
            
            // Check rate limit again before second route
            if mapProvider == .apple {
                let segmentsNeeded = selectedLocations.count - 1
                let remaining = appleMapsProvider.getRemainingRequests()
                
                if remaining < segmentsNeeded {
                    let waitTime = appleMapsProvider.getSecondsUntilReset()
                    
                    for secondsLeft in stride(from: waitTime, through: 1, by: -1) {
                        await MainActor.run {
                            currentStatus = "⏳ Rate limit - waiting \(secondsLeft)s..."
                        }
                        try? await Task.sleep(nanoseconds: 1_000_000_000)
                    }
                    
                    await appleMapsProvider.waitForRateLimitReset()
                }
            }
            
            await MainActor.run {
                currentStatus = "🗺️ Fetching \(algorithm2.shortName) route..."
            }
            
            let alg2Time = bench2?.average ?? 0
            
            // Fetch route 2
            let fetchedRoute2: Route?
            if mapProvider == .apple {
                fetchedRoute2 = await appleMapsProvider.calculateOptimizedRoute(
                    locations: orderedLocations2,
                    algorithm: algorithm2,
                    algorithmTime: alg2Time,
                    benchmark: bench2
                )
            } else {
                fetchedRoute2 = await fetchGoogleRoute(
                    locations: orderedLocations2,
                    algorithm: algorithm2,
                    algorithmTime: alg2Time,
                    benchmark: bench2
                )
            }
            
            await MainActor.run {
                route2 = fetchedRoute2
                isCalculating = false
                showResults = true
                currentStatus = ""
                
                // Save to history
                if let r1 = fetchedRoute1, let r2 = fetchedRoute2 {
                    RunHistoryManager.shared.saveComparisonRun(
                        mapProvider: mapProvider,
                        locationSetName: selectedLocationSet.rawValue,
                        locationCount: selectedLocations.count,
                        isBenchmarkMode: enableBenchmark,
                        benchmarkIterations: enableBenchmark ? benchmarkIterations : nil,
                        route1: r1,
                        route2: r2,
                        benchmark1: bench1,
                        benchmark2: bench2
                    )
                }
            }
        }
    }
    
    /// Run algorithm computation only (no API calls)
    private func runAlgorithmComputation(
        algorithm: AlgorithmType,
        locations: [Location],
        iterations: Int?
    ) -> (orderedLocations: [Location], benchmark: BenchmarkResult?) {
        
        // Handle non-reordering algorithms
        switch algorithm {
        case .appleDefault:
            return (locations, nil)
        case .googleDefault:
            return (locations, nil)
        default:
            break
        }
        
        if let iterations = iterations {
            // Benchmark mode
            let result = BenchmarkUtility.benchmarkTSP(
                algorithm: algorithm,
                locations: locations,
                iterations: iterations
            )
            return (result.orderedLocations, result.benchmark)
        } else {
            // Single run
            let freshLocations = locations.map { location in
                Location(
                    latitude: location.coordinate.latitude,
                    longitude: location.coordinate.longitude,
                    name: location.name,
                    address: location.address
                )
            }
            
            let start = CFAbsoluteTimeGetCurrent()
            var orderedLocations: [Location]
            
            switch algorithm {
            case .tspCustom:
                orderedLocations = TSPSolver.solve2Opt(locations: freshLocations)
            case .tsp3Opt:
                orderedLocations = ThreeOptTSPSolver.findOptimalRoute(locations: freshLocations)
            case .tspLibrary:
                orderedLocations = TSPSolver.solveDynamicProgramming(locations: freshLocations)
            case .greedyNearest:
                orderedLocations = GreedySolver.findOptimalRoute(locations: freshLocations)
            default:
                orderedLocations = freshLocations
            }
            
            let elapsed = CFAbsoluteTimeGetCurrent() - start
            let benchmark = BenchmarkResult(times: [elapsed], iterations: 1)
            return (orderedLocations, benchmark)
        }
    }
    
    /// Fetch Google Maps route with algorithm timing
    private func fetchGoogleRoute(
        locations: [Location],
        algorithm: AlgorithmType,
        algorithmTime: TimeInterval,
        benchmark: BenchmarkResult?
    ) async -> Route? {
        let optimize = algorithm == .googleDefault
        return await googleMapsProvider.calculateOptimizedRouteWithTiming(
            locations: locations,
            optimize: optimize,
            algorithm: algorithm,
            algorithmTime: algorithmTime,
            benchmark: benchmark
        )
    }
}

struct LocationChip: View {
    let location: Location
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            Text(location.name)
                .font(.caption)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(isSelected ? Color.blue : Color.gray.opacity(0.2))
                .foregroundStyle(isSelected ? .white : .primary)
                .clipShape(Capsule())
        }
    }
}

struct ComparisonResultsView: View {
    let route1: Route
    let route2: Route
    let benchmark1: BenchmarkResult?
    let benchmark2: BenchmarkResult?
    let mapProvider: MapProvider
    
    var comparison: AlgorithmComparison {
        AlgorithmComparison(
            algorithm1: route1.algorithmUsed,
            algorithm2: route2.algorithmUsed,
            route1: route1,
            route2: route2,
            mapProvider: mapProvider
        )
    }
    
    var hasBenchmarks: Bool {
        benchmark1 != nil && benchmark2 != nil
    }
    
    var body: some View {
        GroupBox {
            VStack(alignment: .leading, spacing: 15) {
                HStack {
                    Label("Comparison Results", systemImage: "chart.bar")
                        .font(.headline)
                        .foregroundStyle(.purple)
                    
                    if hasBenchmarks {
                        Spacer()
                        HStack(spacing: 4) {
                            Image(systemName: "speedometer")
                            Text("Benchmarked")
                        }
                        .font(.caption)
                        .foregroundStyle(.orange)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(Color.orange.opacity(0.2)))
                    }
                }
                
                // Distance Comparison
                VStack(alignment: .leading, spacing: 8) {
                    Text("Total Distance")
                        .font(.subheadline)
                        .fontWeight(.semibold)
                    
                    ComparisonBar(
                        label1: route1.algorithmUsed.rawValue,
                        value1: route1.totalDistance,
                        label2: route2.algorithmUsed.rawValue,
                        value2: route2.totalDistance,
                        unit: "m",
                        betterIsLower: true
                    )
                    
                    Text("Difference: \(String(format: "%.2f", comparison.distanceDifference))m (\(String(format: "%.1f", comparison.distanceDifferencePercentage))%)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                
                Divider()
                
                // Time Comparison
                VStack(alignment: .leading, spacing: 8) {
                    Text("Estimated Travel Time")
                        .font(.subheadline)
                        .fontWeight(.semibold)
                    
                    ComparisonBar(
                        label1: route1.algorithmUsed.rawValue,
                        value1: route1.estimatedTime,
                        label2: route2.algorithmUsed.rawValue,
                        value2: route2.estimatedTime,
                        unit: "s",
                        betterIsLower: true
                    )
                    
                    Text("Difference: \(String(format: "%.1f", comparison.timeDifference))s")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                
                Divider()
                
                // Algorithm Time Comparison
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 4) {
                        Image(systemName: "cpu")
                            .foregroundStyle(.orange)
                        Text("Algorithm Time")
                            .font(.subheadline)
                            .fontWeight(.semibold)
                        
                        if hasBenchmarks {
                            Text("(averaged)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    
                    TimingComparisonBar(
                        label1: route1.algorithmUsed.rawValue,
                        time1: route1.algorithmTime,
                        label2: route2.algorithmUsed.rawValue,
                        time2: route2.algorithmTime,
                        color: .orange
                    )
                    
                    Text("Difference: \(formatTimeDifference(comparison.algorithmTimeDifference))")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                
                // Benchmark details if available
                if hasBenchmarks, let b1 = benchmark1, let b2 = benchmark2 {
                    Divider()
                    
                    // Standard Deviation Comparison
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(spacing: 4) {
                            Image(systemName: "plusminus")
                                .foregroundStyle(.purple)
                            Text("Standard Deviation")
                                .font(.subheadline)
                                .fontWeight(.semibold)
                        }
                        
                        TimingComparisonBar(
                            label1: route1.algorithmUsed.rawValue,
                            time1: b1.standardDeviation,
                            label2: route2.algorithmUsed.rawValue,
                            time2: b2.standardDeviation,
                            color: .purple
                        )
                        
                        HStack(spacing: 20) {
                            Text("\(route1.algorithmUsed.rawValue): CV \(b1.formattedCoefficientOfVariation)")
                                .font(.caption)
                                .foregroundStyle(b1.coefficientOfVariation < 20 ? .green : .orange)
                            
                            Text("\(route2.algorithmUsed.rawValue): CV \(b2.formattedCoefficientOfVariation)")
                                .font(.caption)
                                .foregroundStyle(b2.coefficientOfVariation < 20 ? .green : .orange)
                        }
                    }
                    
                    Divider()
                    
                    // Range Comparison
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(spacing: 4) {
                            Image(systemName: "arrow.left.and.right")
                                .foregroundStyle(.secondary)
                            Text("Time Range (min - max)")
                                .font(.subheadline)
                                .fontWeight(.semibold)
                        }
                        
                        HStack(spacing: 20) {
                            VStack(alignment: .leading) {
                                Text(route1.algorithmUsed.rawValue)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                Text(b1.formattedRange)
                                    .font(.caption)
                                    .fontWeight(.medium)
                            }
                            
                            VStack(alignment: .leading) {
                                Text(route2.algorithmUsed.rawValue)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                Text(b2.formattedRange)
                                    .font(.caption)
                                    .fontWeight(.medium)
                            }
                        }
                    }
                }
                
                Divider()
                
                // API Time Comparison
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 4) {
                        Image(systemName: "network")
                            .foregroundStyle(.blue)
                        Text("API Time")
                            .font(.subheadline)
                            .fontWeight(.semibold)
                    }
                    
                    TimingComparisonBar(
                        label1: route1.algorithmUsed.rawValue,
                        time1: route1.apiTime,
                        label2: route2.algorithmUsed.rawValue,
                        time2: route2.apiTime,
                        color: .blue
                    )
                    
                    Text("Difference: \(formatTimeDifference(abs(route1.apiTime - route2.apiTime)))")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                
                Divider()
                
                // Total Time Comparison
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 4) {
                        Image(systemName: "sum")
                            .foregroundStyle(.secondary)
                        Text("Total Calculation Time")
                            .font(.subheadline)
                            .fontWeight(.semibold)
                    }
                    
                    TimingComparisonBar(
                        label1: route1.algorithmUsed.rawValue,
                        time1: route1.totalTime,
                        label2: route2.algorithmUsed.rawValue,
                        time2: route2.totalTime,
                        color: .gray
                    )
                    
                    Text("Difference: \(formatTimeDifference(comparison.calculationTimeDifference))")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                
                Divider()
                
                // Summary Cards
                SummaryCardsView(route1: route1, route2: route2, benchmark1: benchmark1, benchmark2: benchmark2)
                
                // Winner
                if let winner = determineWinner() {
                    HStack {
                        Image(systemName: "trophy.fill")
                            .foregroundStyle(.yellow)
                        Text("\(winner) performs better overall")
                            .font(.caption)
                            .fontWeight(.medium)
                    }
                    .padding(.top, 5)
                }
            }
        }
        .padding(.horizontal)
    }
    
    private func formatTimeDifference(_ time: TimeInterval) -> String {
        if time < 0.001 {
            return String(format: "%.0f µs", time * 1_000_000)
        } else if time < 1.0 {
            return String(format: "%.2f ms", time * 1000)
        } else {
            return String(format: "%.2f s", time)
        }
    }
    
    private func determineWinner() -> String? {
        var score1 = 0
        var score2 = 0
        
        // Route quality (weighted more)
        if route1.totalDistance < route2.totalDistance { score1 += 2 } else if route2.totalDistance < route1.totalDistance { score2 += 2 }
        if route1.estimatedTime < route2.estimatedTime { score1 += 2 } else if route2.estimatedTime < route1.estimatedTime { score2 += 2 }
        
        // Algorithm efficiency
        if route1.algorithmTime < route2.algorithmTime { score1 += 1 } else if route2.algorithmTime < route1.algorithmTime { score2 += 1 }
        
        if score1 > score2 {
            return route1.algorithmUsed.rawValue
        } else if score2 > score1 {
            return route2.algorithmUsed.rawValue
        }
        return nil
    }
}

// MARK: - Summary Cards View
struct SummaryCardsView: View {
    let route1: Route
    let route2: Route
    let benchmark1: BenchmarkResult?
    let benchmark2: BenchmarkResult?
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Quick Summary")
                .font(.subheadline)
                .fontWeight(.semibold)
            
            HStack(spacing: 10) {
                // Route 1 Card
                SummaryCard(
                    title: route1.algorithmUsed.rawValue,
                    algorithmTime: route1.formattedAlgorithmTime,
                    stdDev: benchmark1?.formattedStandardDeviation,
                    apiTime: route1.formattedApiTime,
                    totalTime: route1.formattedTotalTime,
                    distance: formatDistance(route1.totalDistance),
                    isWinner: route1.totalDistance <= route2.totalDistance
                )
                
                // Route 2 Card
                SummaryCard(
                    title: route2.algorithmUsed.rawValue,
                    algorithmTime: route2.formattedAlgorithmTime,
                    stdDev: benchmark2?.formattedStandardDeviation,
                    apiTime: route2.formattedApiTime,
                    totalTime: route2.formattedTotalTime,
                    distance: formatDistance(route2.totalDistance),
                    isWinner: route2.totalDistance < route1.totalDistance
                )
            }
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

struct SummaryCard: View {
    let title: String
    let algorithmTime: String
    let stdDev: String?
    let apiTime: String
    let totalTime: String
    let distance: String
    let isWinner: Bool
    
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(title)
                    .font(.caption)
                    .fontWeight(.semibold)
                    .lineLimit(1)
                
                if isWinner {
                    Image(systemName: "star.fill")
                        .font(.caption2)
                        .foregroundStyle(.yellow)
                }
            }
            
            Divider()
            
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Image(systemName: "cpu")
                        .font(.system(size: 8))
                        .foregroundStyle(.orange)
                    Text(algorithmTime)
                        .font(.caption2)
                }
                
                if let stdDev = stdDev {
                    HStack {
                        Image(systemName: "plusminus")
                            .font(.system(size: 8))
                            .foregroundStyle(.purple)
                        Text(stdDev)
                            .font(.caption2)
                    }
                }
                
                HStack {
                    Image(systemName: "network")
                        .font(.system(size: 8))
                        .foregroundStyle(.blue)
                    Text(apiTime)
                        .font(.caption2)
                }
                
                HStack {
                    Image(systemName: "sum")
                        .font(.system(size: 8))
                        .foregroundStyle(.secondary)
                    Text(totalTime)
                        .font(.caption2)
                        .fontWeight(.medium)
                }
                
                Divider()
                
                HStack {
                    Image(systemName: "arrow.triangle.swap")
                        .font(.system(size: 8))
                        .foregroundStyle(.green)
                    Text(distance)
                        .font(.caption2)
                        .fontWeight(.medium)
                }
            }
        }
        .padding(10)
        .frame(maxWidth: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(isWinner ? Color.green.opacity(0.1) : Color.gray.opacity(0.1))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(isWinner ? Color.green.opacity(0.3) : Color.clear, lineWidth: 1)
        )
    }
}

// MARK: - Timing Comparison Bar
struct TimingComparisonBar: View {
    let label1: String
    let time1: TimeInterval
    let label2: String
    let time2: TimeInterval
    let color: Color
    
    var maxTime: TimeInterval {
        max(time1, time2, 0.000001)
    }
    
    var body: some View {
        VStack(spacing: 8) {
            // Bar 1
            HStack {
                Text(label1)
                    .font(.caption)
                    .frame(width: 100, alignment: .leading)
                    .lineLimit(1)
                
                GeometryReader { geometry in
                    ZStack(alignment: .leading) {
                        Rectangle()
                            .fill(Color.gray.opacity(0.2))
                            .frame(height: 20)
                        
                        Rectangle()
                            .fill(time1 <= time2 ? color : color.opacity(0.5))
                            .frame(width: max(geometry.size.width * CGFloat(time1 / maxTime), 2), height: 20)
                    }
                }
                .frame(height: 20)
                
                Text(formatTime(time1))
                    .font(.caption)
                    .fontWeight(.medium)
                    .frame(width: 70, alignment: .trailing)
            }
            
            // Bar 2
            HStack {
                Text(label2)
                    .font(.caption)
                    .frame(width: 100, alignment: .leading)
                    .lineLimit(1)
                
                GeometryReader { geometry in
                    ZStack(alignment: .leading) {
                        Rectangle()
                            .fill(Color.gray.opacity(0.2))
                            .frame(height: 20)
                        
                        Rectangle()
                            .fill(time2 <= time1 ? color : color.opacity(0.5))
                            .frame(width: max(geometry.size.width * CGFloat(time2 / maxTime), 2), height: 20)
                    }
                }
                .frame(height: 20)
                
                Text(formatTime(time2))
                    .font(.caption)
                    .fontWeight(.medium)
                    .frame(width: 70, alignment: .trailing)
            }
        }
    }
    
    private func formatTime(_ time: TimeInterval) -> String {
        if time < 0.001 {
            return String(format: "%.0f µs", time * 1_000_000)
        } else if time < 1.0 {
            return String(format: "%.2f ms", time * 1000)
        } else {
            return String(format: "%.2f s", time)
        }
    }
}

struct ComparisonBar: View {
    let label1: String
    let value1: Double
    let label2: String
    let value2: Double
    let unit: String
    let betterIsLower: Bool
    
    var maxValue: Double {
        max(value1, value2)
    }
    
    var body: some View {
        VStack(spacing: 8) {
            // Bar 1
            HStack {
                Text(label1)
                    .font(.caption)
                    .frame(width: 100, alignment: .leading)
                    .lineLimit(1)
                
                GeometryReader { geometry in
                    ZStack(alignment: .leading) {
                        Rectangle()
                            .fill(Color.gray.opacity(0.2))
                            .frame(height: 20)
                        
                        Rectangle()
                            .fill(value1 <= value2 ? Color.green : Color.orange)
                            .frame(width: geometry.size.width * CGFloat(value1 / maxValue), height: 20)
                    }
                }
                .frame(height: 20)
                
                Text(formatValue(value1) + " " + unit)
                    .font(.caption)
                    .fontWeight(.medium)
                    .frame(width: 70, alignment: .trailing)
            }
            
            // Bar 2
            HStack {
                Text(label2)
                    .font(.caption)
                    .frame(width: 100, alignment: .leading)
                    .lineLimit(1)
                
                GeometryReader { geometry in
                    ZStack(alignment: .leading) {
                        Rectangle()
                            .fill(Color.gray.opacity(0.2))
                            .frame(height: 20)
                        
                        Rectangle()
                            .fill(value2 <= value1 ? Color.green : Color.orange)
                            .frame(width: geometry.size.width * CGFloat(value2 / maxValue), height: 20)
                    }
                }
                .frame(height: 20)
                
                Text(formatValue(value2) + " " + unit)
                    .font(.caption)
                    .fontWeight(.medium)
                    .frame(width: 70, alignment: .trailing)
            }
        }
    }
    
    private func formatValue(_ value: Double) -> String {
        if value >= 1000 {
            return String(format: "%.1fk", value / 1000)
        } else if value >= 100 {
            return String(format: "%.0f", value)
        } else {
            return String(format: "%.1f", value)
        }
    }
}

#Preview {
    ComparisonView(
        appleMapsProvider: AppleMapsProvider(),
        googleMapsProvider: GoogleMapsProvider()
    )
}
