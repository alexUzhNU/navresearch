//
//  TestLabView.swift
//  NavResearch
//
//  Created by Alex Gav on 06.11.2025.
//


import SwiftUI
import MapKit
import GoogleMaps
import CoreLocation

struct TestLabView: View {
    @ObservedObject var appleMapsProvider: AppleMapsProvider
    @ObservedObject var googleMapsProvider: GoogleMapsProvider
    @EnvironmentObject var locationManager: LocationManager
    
    @State private var customLocations: [Location] = []
    @State private var selectedAlgorithm: AlgorithmType = .tspCustom
    @State private var selectedMapProvider: MapProvider = .apple
    @State private var numberOfRandomPoints = 5
    @State private var testResults: [TestResult] = []
    @State private var isRunningTest = false
    @State private var showAddLocation = false
    @State private var searchText = ""
    @State private var currentStatus = ""
    
    // Benchmark settings
    @State private var enableBenchmark = false
    @State private var benchmarkIterations = 10
    
    // Route visualization
    @State private var lastRoute: Route?
    @State private var lastBenchmark: BenchmarkResult?
    @State private var showRouteMap = false
    
    @State private var mapRegion = MKCoordinateRegion(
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
                    // Test Configuration
                    GroupBox {
                        VStack(alignment: .leading, spacing: 15) {
                            Label("Test Configuration", systemImage: "flask")
                                .font(.headline)
                                .foregroundStyle(.blue)
                            
                            // Algorithm Selection
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Algorithm")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                
                                Picker("Algorithm", selection: $selectedAlgorithm) {
                                    ForEach(AlgorithmType.allCases, id: \.self) { algorithm in
                                        Text(algorithm.rawValue).tag(algorithm)
                                    }
                                }
                                .pickerStyle(.menu)
                            }
                            
                            // Map Provider Selection
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Map Provider")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                
                                Picker("Map Provider", selection: $selectedMapProvider) {
                                    ForEach(MapProvider.allCases, id: \.self) { provider in
                                        Text(provider.rawValue).tag(provider)
                                    }
                                }
                                .pickerStyle(.segmented)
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
                                        Text("Run algorithm multiple times to get accurate timing with standard deviation")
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
                    
                    // Location Management
                    GroupBox {
                        VStack(alignment: .leading, spacing: 15) {
                            HStack {
                                Label("Test Locations", systemImage: "mappin.and.ellipse")
                                    .font(.headline)
                                    .foregroundStyle(.green)
                                
                                Spacer()
                                
                                Button(action: { showAddLocation = true }) {
                                    Image(systemName: "plus.circle.fill")
                                        .foregroundStyle(.blue)
                                }
                            }
                            
                            if customLocations.isEmpty {
                                Text("No custom locations added")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .frame(maxWidth: .infinity, alignment: .center)
                                    .padding(.vertical, 20)
                            } else {
                                ForEach(Array(customLocations.enumerated()), id: \.element.id) { index, location in
                                    HStack {
                                        Text("\(index + 1)")
                                            .font(.caption)
                                            .fontWeight(.bold)
                                            .foregroundStyle(.white)
                                            .frame(width: 22, height: 22)
                                            .background(Circle().fill(Color.blue))
                                        
                                        VStack(alignment: .leading) {
                                            Text(location.name)
                                                .font(.subheadline)
                                            if let address = location.address {
                                                Text(address)
                                                    .font(.caption)
                                                    .foregroundStyle(.secondary)
                                            }
                                        }
                                        
                                        Spacer()
                                        
                                        Button(action: { removeLocation(location) }) {
                                            Image(systemName: "trash")
                                                .foregroundStyle(.red)
                                        }
                                    }
                                    .padding(.vertical, 4)
                                }
                            }
                            
                            Divider()
                            
                            // Random Points Generator
                            VStack(alignment: .leading, spacing: 10) {
                                Text("Random Points Generator")
                                    .font(.subheadline)
                                    .fontWeight(.semibold)
                                
                                HStack {
                                    Stepper("Points: \(numberOfRandomPoints)", value: $numberOfRandomPoints, in: 3...20)
                                        .font(.caption)
                                    
                                    Button("Generate") {
                                        generateRandomPoints()
                                    }
                                    .buttonStyle(.bordered)
                                }
                            }
                            
                            // Preset Scenarios
                            VStack(alignment: .leading, spacing: 10) {
                                Text("Preset Scenarios")
                                    .font(.subheadline)
                                    .fontWeight(.semibold)
                                
                                ScrollView(.horizontal, showsIndicators: false) {
                                    HStack(spacing: 8) {
                                        Button("Bay Area (8)") {
                                            loadPreset(Location.sampleLocations)
                                        }
                                        .buttonStyle(.bordered)
                                        .font(.caption)
                                        
                                        Button("Extended (15)") {
                                            loadPreset(Location.extendedBayAreaLocations)
                                        }
                                        .buttonStyle(.bordered)
                                        .font(.caption)
                                        
                                        Button("Large (20)") {
                                            loadPreset(Location.largeBayAreaLocations)
                                        }
                                        .buttonStyle(.bordered)
                                        .font(.caption)
                                        
                                        Button("SF Landmarks") {
                                            loadPreset(Location.sfLandmarks)
                                        }
                                        .buttonStyle(.bordered)
                                        .font(.caption)
                                        
                                        Button("Delivery (12)") {
                                            loadPreset(Location.deliveryRoute)
                                        }
                                        .buttonStyle(.bordered)
                                        .font(.caption)
                                        
                                        Button("Clustered") {
                                            loadPreset(Location.clusteredLocations)
                                        }
                                        .buttonStyle(.bordered)
                                        .font(.caption)
                                        
                                        Button("NYC (26)") {
                                            loadPreset(Location.newYorkLocations)
                                        }
                                        .buttonStyle(.bordered)
                                        .tint(.orange)
                                        .font(.caption)
                                    }
                                }
                                
                                Button("Clear All") {
                                    customLocations.removeAll()
                                    lastRoute = nil
                                    lastBenchmark = nil
                                    showRouteMap = false
                                }
                                .buttonStyle(.bordered)
                                .font(.caption)
                                .foregroundStyle(.red)
                            }
                        }
                    }
                    .padding(.horizontal)
                    
                    GroupBox {
                        VStack(alignment: .leading, spacing: 15) {
                            Label("Test Controls", systemImage: "play.circle")
                                .font(.headline)
                                .foregroundStyle(.orange)
                                .frame(maxWidth: .infinity, alignment: .leading)
                            
                            HStack(spacing: 15) {
                                Button(action: runSingleTest) {
                                    if isRunningTest {
                                        HStack {
                                            ProgressView()
                                                .scaleEffect(0.8)
                                            Text(currentStatus)
                                                .font(.caption)
                                        }
                                    } else {
                                        Label(enableBenchmark ? "Run Benchmark" : "Run Test", systemImage: enableBenchmark ? "speedometer" : "play.fill")
                                    }
                                }
                                .buttonStyle(.borderedProminent)
                                .disabled(customLocations.count < 3 || isRunningTest)
                                
                                Button(action: runBenchmarkAll) {
                                    Label("Benchmark All", systemImage: "timer")
                                }
                                .buttonStyle(.bordered)
                                .disabled(customLocations.count < 3 || isRunningTest)
                            }
                        }
                    }
                    .padding(.horizontal)
                    
                    if showRouteMap, let route = lastRoute {
                        GroupBox {
                            VStack(alignment: .leading, spacing: 12) {
                                HStack {
                                    Label("Route Visualization", systemImage: "map")
                                        .font(.headline)
                                        .foregroundStyle(.green)
                                    
                                    Spacer()
                                    
                                    Text(route.algorithmUsed.rawValue)
                                        .font(.caption)
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 4)
                                        .background(Capsule().fill(Color.blue.opacity(0.2)))
                                }
                                
                                RouteOrderView(route: route)
                                
                                // Map
                                if selectedMapProvider == .apple {
                                    AppleMapView(
                                        routes: route.mkRoutes,
                                        locations: getMainLocations(from: route),
                                        region: $mapRegion
                                    )
                                    .frame(height: 300)
                                    .clipShape(RoundedRectangle(cornerRadius: 10))
                                } else {
                                    GoogleMapView(
                                        routes: route.gmsPaths,
                                        locations: getMainLocations(from: route),
                                        camera: $googleCamera
                                    )
                                    .frame(height: 300)
                                    .clipShape(RoundedRectangle(cornerRadius: 10))
                                }
                                
                                RouteStatsView(route: route, benchmark: lastBenchmark)
                            }
                        }
                        .padding(.horizontal)
                    }
                    
                    if !testResults.isEmpty {
                        GroupBox {
                            VStack(alignment: .leading, spacing: 15) {
                                Label("Test Results", systemImage: "doc.text")
                                    .font(.headline)
                                    .foregroundStyle(.purple)
                                
                                ForEach(testResults) { result in
                                    TestResultRow(result: result)
                                    if result != testResults.last {
                                        Divider()
                                    }
                                }
                                
                                Button("Export Results") {
                                    exportResults()
                                }
                                .buttonStyle(.bordered)
                                .font(.caption)
                            }
                        }
                        .padding(.horizontal)
                    }
                    
                    Spacer(minLength: 20)
                }
            }
            .navigationTitle("Test Lab")
            .sheet(isPresented: $showAddLocation) {
                AddLocationView(customLocations: $customLocations)
            }
        }
    }
    
    private func getMainLocations(from route: Route) -> [Location] {
        route.waypoints.filter { !$0.name.starts(with: "Waypoint") }
    }
    
    private func removeLocation(_ location: Location) {
        customLocations.removeAll { $0.id == location.id }
    }
    
    private func generateRandomPoints() {
        customLocations.removeAll()
        lastRoute = nil
        lastBenchmark = nil
        showRouteMap = false
        
        let centerLat = 37.5
        let centerLon = -122.2
        let range = 0.5
        
        for i in 1...numberOfRandomPoints {
            let lat = centerLat + Double.random(in: -range...range)
            let lon = centerLon + Double.random(in: -range...range)
            
            let location = Location(
                latitude: lat,
                longitude: lon,
                name: "Random Point \(i)",
                address: String(format: "%.4f, %.4f", lat, lon)
            )
            customLocations.append(location)
        }
    }
    
    private func loadPreset(_ locations: [Location]) {
        lastRoute = nil
        lastBenchmark = nil
        showRouteMap = false
        customLocations = locations
    }
    
    private func runSingleTest() {
        guard customLocations.count >= 3 else { return }
        
        isRunningTest = true
        currentStatus = "Running..."
        
        // Clear previous results
        lastRoute = nil
        lastBenchmark = nil
        
        Task {
            let iterations = enableBenchmark ? benchmarkIterations : nil
            
            await MainActor.run {
                currentStatus = "Running \(selectedAlgorithm.rawValue)..."
            }
            
            // Small delay for UI
            try? await Task.sleep(nanoseconds: 100_000_000)
            
            var route: Route?
            var benchmark: BenchmarkResult?
            
            if selectedMapProvider == .apple {
                let result = await appleMapsProvider.applyAlgorithm(selectedAlgorithm, to: customLocations, benchmarkIterations: iterations)
                route = result.route
                benchmark = result.benchmark
            } else {
                let result = await googleMapsProvider.applyAlgorithm(selectedAlgorithm, to: customLocations, benchmarkIterations: iterations)
                route = result.route
                benchmark = result.benchmark
            }
            
            if let route = route {
                let result = TestResult(
                    algorithm: selectedAlgorithm,
                    mapProvider: selectedMapProvider,
                    numberOfLocations: customLocations.count,
                    totalDistance: route.totalDistance,
                    estimatedTime: route.estimatedTime,
                    algorithmTime: route.algorithmTime,
                    apiTime: route.apiTime,
                    totalTime: route.totalTime,
                    timestamp: Date(),
                    benchmark: benchmark
                )
                
                await MainActor.run {
                    testResults.insert(result, at: 0)
                    lastRoute = route
                    lastBenchmark = benchmark
                    showRouteMap = true
                    updateMapRegion()
                    isRunningTest = false
                    currentStatus = ""
                    
                    // Save to history
                    RunHistoryManager.shared.saveTestLabRun(
                        mapProvider: selectedMapProvider,
                        locationSetName: getLocationSetName(),
                        locationCount: customLocations.count,
                        isBenchmarkMode: enableBenchmark,
                        benchmarkIterations: enableBenchmark ? benchmarkIterations : nil,
                        route: route,
                        benchmark: benchmark
                    )
                }
            } else {
                await MainActor.run {
                    isRunningTest = false
                    currentStatus = ""
                }
            }
        }
    }
    
    private func getLocationSetName() -> String {
        if customLocations.count == Location.sampleLocations.count &&
            customLocations.first?.name == Location.sampleLocations.first?.name {
            return "Bay Area"
        } else if customLocations.count == Location.extendedBayAreaLocations.count &&
                    customLocations.first?.name == Location.extendedBayAreaLocations.first?.name {
            return "Extended Bay Area"
        } else if customLocations.count == Location.largeBayAreaLocations.count &&
                    customLocations.first?.name == Location.largeBayAreaLocations.first?.name {
            return "Large Bay Area"
        } else if customLocations.count == Location.sfLandmarks.count &&
                    customLocations.first?.name == Location.sfLandmarks.first?.name {
            return "SF Landmarks"
        } else if customLocations.count == Location.deliveryRoute.count &&
                    customLocations.first?.name == Location.deliveryRoute.first?.name {
            return "Delivery Route"
        } else if customLocations.count == Location.clusteredLocations.count &&
                    customLocations.first?.name == Location.clusteredLocations.first?.name {
            return "Clustered"
        } else if customLocations.count == Location.newYorkLocations.count &&
                    customLocations.first?.name == Location.newYorkLocations.first?.name {
            return "NYC"
        } else if customLocations.first?.name.starts(with: "Random") == true {
            return "Random Points"
        } else {
            return "Custom"
        }
    }
    
    private func runBenchmarkAll() {
        guard customLocations.count >= 3 else { return }
        
        isRunningTest = true
        testResults.removeAll()
        lastRoute = nil
        lastBenchmark = nil
        showRouteMap = false
        
        let iterations = enableBenchmark ? benchmarkIterations : nil
        
        Task {
            // Run algorithms SEQUENTIALLY for fair comparison
            for algorithm in AlgorithmType.allCases {
                for provider in MapProvider.allCases {
                    // Skip incompatible combinations
                    if (algorithm == .appleDefault && provider == .google) ||
                        (algorithm == .googleDefault && provider == .apple) {
                        continue
                    }
                    
                    // Check if Apple Maps needs to wait for rate limit
                    if provider == .apple {
                        let remaining = appleMapsProvider.getRemainingRequests()
                        let needed = customLocations.count - 1 // segments needed
                        
                        if remaining < needed {
                            let waitTime = appleMapsProvider.getSecondsUntilReset()
                            await MainActor.run {
                                currentStatus = "⏳ Rate limit - waiting \(waitTime)s..."
                            }
                            await appleMapsProvider.waitForRateLimitReset()
                        }
                    }
                    
                    await MainActor.run {
                        currentStatus = "\(algorithm.rawValue) on \(provider.rawValue)..."
                    }
                    
                    // Delay between tests for isolation
                    try? await Task.sleep(nanoseconds: 300_000_000) // 300ms
                    
                    var route: Route?
                    var benchmark: BenchmarkResult?
                    
                    if provider == .apple {
                        let result = await appleMapsProvider.applyAlgorithm(algorithm, to: customLocations, benchmarkIterations: iterations)
                        route = result.route
                        benchmark = result.benchmark
                    } else {
                        let result = await googleMapsProvider.applyAlgorithm(algorithm, to: customLocations, benchmarkIterations: iterations)
                        route = result.route
                        benchmark = result.benchmark
                    }
                    
                    if let route = route {
                        let result = TestResult(
                            algorithm: algorithm,
                            mapProvider: provider,
                            numberOfLocations: customLocations.count,
                            totalDistance: route.totalDistance,
                            estimatedTime: route.estimatedTime,
                            algorithmTime: route.algorithmTime,
                            apiTime: route.apiTime,
                            totalTime: route.totalTime,
                            timestamp: Date(),
                            benchmark: benchmark
                        )
                        
                        await MainActor.run {
                            testResults.append(result)
                            
                            // Save each result to history
                            RunHistoryManager.shared.saveTestLabRun(
                                mapProvider: provider,
                                locationSetName: getLocationSetName(),
                                locationCount: customLocations.count,
                                isBenchmarkMode: enableBenchmark,
                                benchmarkIterations: enableBenchmark ? benchmarkIterations : nil,
                                route: route,
                                benchmark: benchmark
                            )
                        }
                    }
                }
            }
            
            await MainActor.run {
                isRunningTest = false
                currentStatus = ""
            }
        }
    }
    
    private func updateMapRegion() {
        guard !customLocations.isEmpty else { return }
        
        let lats = customLocations.map { $0.coordinate.latitude }
        let lons = customLocations.map { $0.coordinate.longitude }
        
        let centerLat = (lats.min()! + lats.max()!) / 2
        let centerLon = (lons.min()! + lons.max()!) / 2
        let latDelta = (lats.max()! - lats.min()!) * 1.5
        let lonDelta = (lons.max()! - lons.min()!) * 1.5
        
        mapRegion = MKCoordinateRegion(
            center: CLLocationCoordinate2D(latitude: centerLat, longitude: centerLon),
            span: MKCoordinateSpan(latitudeDelta: max(latDelta, 0.05), longitudeDelta: max(lonDelta, 0.05))
        )
        
        googleCamera = GMSCameraPosition.camera(
            withLatitude: centerLat,
            longitude: centerLon,
            zoom: 11
        )
    }
    
    private func exportResults() {
        var csv = "Algorithm,Map Provider,Locations,Distance (m),Travel Time (s),Algorithm Time (ms),Std Dev (ms),API Time (ms),Total Time (ms),Iterations,Timestamp\n"
        
        for result in testResults {
            csv += "\(result.algorithm.rawValue),"
            csv += "\(result.mapProvider.rawValue),"
            csv += "\(result.numberOfLocations),"
            csv += "\(String(format: "%.2f", result.totalDistance)),"
            csv += "\(String(format: "%.2f", result.estimatedTime)),"
            csv += "\(String(format: "%.4f", result.algorithmTime * 1000)),"
            if let benchmark = result.benchmark {
                csv += "\(String(format: "%.4f", benchmark.standardDeviation * 1000)),"
            } else {
                csv += "N/A,"
            }
            csv += "\(String(format: "%.2f", result.apiTime * 1000)),"
            csv += "\(String(format: "%.2f", result.totalTime * 1000)),"
            csv += "\(result.benchmark?.iterations ?? 1),"
            csv += "\(result.timestamp)\n"
        }
        
        print(csv)
    }
}

// MARK: - Route Stats View
struct RouteStatsView: View {
    let route: Route
    let benchmark: BenchmarkResult?
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // Distance and travel time
            HStack(spacing: 20) {
                VStack(alignment: .leading) {
                    Text("Distance")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(formatDistance(route.totalDistance))
                        .font(.subheadline)
                        .fontWeight(.semibold)
                }
                
                VStack(alignment: .leading) {
                    Text("Est. Travel")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(formatTravelTime(route.estimatedTime))
                        .font(.subheadline)
                        .fontWeight(.semibold)
                }
            }
            
            Divider()
            
            if let benchmark = benchmark {
                BenchmarkResultView(benchmark: benchmark)
            } else {
                HStack(spacing: 15) {
                    VStack(alignment: .leading) {
                        HStack(spacing: 4) {
                            Image(systemName: "cpu")
                                .font(.caption2)
                            Text("Algorithm")
                                .font(.caption)
                        }
                        .foregroundStyle(.orange)
                        Text(route.formattedAlgorithmTime)
                            .font(.subheadline)
                            .fontWeight(.semibold)
                            .foregroundStyle(.orange)
                    }
                    
                    VStack(alignment: .leading) {
                        HStack(spacing: 4) {
                            Image(systemName: "network")
                                .font(.caption2)
                            Text("API Calls")
                                .font(.caption)
                        }
                        .foregroundStyle(.blue)
                        Text(route.formattedApiTime)
                            .font(.subheadline)
                            .fontWeight(.semibold)
                            .foregroundStyle(.blue)
                    }
                    
                    VStack(alignment: .leading) {
                        HStack(spacing: 4) {
                            Image(systemName: "sum")
                                .font(.caption2)
                            Text("Total")
                                .font(.caption)
                        }
                        .foregroundStyle(.secondary)
                        Text(route.formattedTotalTime)
                            .font(.subheadline)
                            .fontWeight(.semibold)
                    }
                }
            }
        }
        .padding(.top, 5)
    }
    
    private func formatDistance(_ meters: Double) -> String {
        if meters >= 1000 {
            return String(format: "%.1f km", meters / 1000)
        } else {
            return String(format: "%.0f m", meters)
        }
    }
    
    private func formatTravelTime(_ seconds: TimeInterval) -> String {
        let hours = Int(seconds) / 3600
        let minutes = Int(seconds) % 3600 / 60
        
        if hours > 0 {
            return "\(hours)h \(minutes)m"
        } else {
            return "\(minutes) min"
        }
    }
}

struct BenchmarkResultView: View {
    let benchmark: BenchmarkResult
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: "speedometer")
                    .foregroundStyle(.orange)
                Text("Benchmark Results (\(benchmark.iterations) iterations)")
                    .font(.caption)
                    .fontWeight(.semibold)
            }
            
            HStack(spacing: 15) {
                VStack(alignment: .leading) {
                    Text("Average")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                    Text(benchmark.formattedAverage)
                        .font(.subheadline)
                        .fontWeight(.semibold)
                        .foregroundStyle(.orange)
                }
                
                VStack(alignment: .leading) {
                    Text("Std Dev")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                    Text("±\(benchmark.formattedStandardDeviation)")
                        .font(.subheadline)
                        .fontWeight(.semibold)
                        .foregroundStyle(.purple)
                }
                
                VStack(alignment: .leading) {
                    Text("Range")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                    Text(benchmark.formattedRange)
                        .font(.caption)
                        .fontWeight(.medium)
                        .foregroundStyle(.secondary)
                }
            }
            
            HStack {
                Text("Coefficient of Variation:")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                Text(benchmark.formattedCoefficientOfVariation)
                    .font(.caption2)
                    .fontWeight(.medium)
                    .foregroundStyle(benchmark.coefficientOfVariation < 20 ? .green : .orange)
                
                if benchmark.coefficientOfVariation < 20 {
                    Text("(stable)")
                        .font(.caption2)
                        .foregroundStyle(.green)
                } else {
                    Text("(high variance)")
                        .font(.caption2)
                        .foregroundStyle(.orange)
                }
            }
        }
        .padding(10)
        .background(RoundedRectangle(cornerRadius: 8).fill(Color.orange.opacity(0.1)))
    }
}

struct RouteOrderView: View {
    let route: Route
    
    var mainLocations: [Location] {
        route.waypoints.filter { !$0.name.starts(with: "Waypoint") }
    }
    
    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 4) {
                ForEach(Array(mainLocations.enumerated()), id: \.element.id) { index, location in
                    HStack(spacing: 4) {
                        VStack(spacing: 2) {
                            Text("\(index + 1)")
                                .font(.caption2)
                                .fontWeight(.bold)
                                .foregroundStyle(.white)
                                .frame(width: 18, height: 18)
                                .background(Circle().fill(colorForIndex(index)))
                            
                            Text(location.name)
                                .font(.caption2)
                                .lineLimit(1)
                                .frame(maxWidth: 60)
                        }
                        
                        if index < mainLocations.count - 1 {
                            Image(systemName: "arrow.right")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
            .padding(.vertical, 8)
        }
    }
    
    private func colorForIndex(_ index: Int) -> Color {
        if index == 0 {
            return .green
        } else if index == mainLocations.count - 1 {
            return .red
        } else {
            return .blue
        }
    }
}

struct TestResult: Identifiable, Equatable {
    let id = UUID()
    let algorithm: AlgorithmType
    let mapProvider: MapProvider
    let numberOfLocations: Int
    let totalDistance: Double
    let estimatedTime: TimeInterval
    let algorithmTime: TimeInterval
    let apiTime: TimeInterval
    let totalTime: TimeInterval
    let timestamp: Date
    let benchmark: BenchmarkResult?
    
    var calculationTime: TimeInterval { totalTime }
    
    var hasBenchmark: Bool {
        benchmark != nil
    }
    
    static func == (lhs: TestResult, rhs: TestResult) -> Bool {
        lhs.id == rhs.id
    }
    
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

struct TestResultRow: View {
    let result: TestResult
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(result.algorithm.rawValue)
                    .font(.subheadline)
                    .fontWeight(.semibold)
                
                Text("on")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                
                Text(result.mapProvider.rawValue)
                    .font(.subheadline)
                    .fontWeight(.semibold)
                
                if result.hasBenchmark {
                    Image(systemName: "speedometer")
                        .font(.caption)
                        .foregroundStyle(.orange)
                }
            }
            
            HStack(spacing: 20) {
                VStack(alignment: .leading) {
                    Text("Locations")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text("\(result.numberOfLocations)")
                        .font(.caption)
                        .fontWeight(.medium)
                }
                
                VStack(alignment: .leading) {
                    Text("Distance")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(formatDistance(result.totalDistance))
                        .font(.caption)
                        .fontWeight(.medium)
                }
                
                VStack(alignment: .leading) {
                    Text("Travel Time")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(formatTime(result.estimatedTime))
                        .font(.caption)
                        .fontWeight(.medium)
                }
            }
            
            // Second row: Timing breakdown
            HStack(spacing: 15) {
                VStack(alignment: .leading) {
                    HStack(spacing: 2) {
                        Image(systemName: "cpu")
                            .font(.system(size: 8))
                        Text("Algorithm")
                            .font(.caption2)
                    }
                    .foregroundStyle(.orange)
                    Text(result.formattedAlgorithmTime)
                        .font(.caption)
                        .fontWeight(.semibold)
                        .foregroundStyle(.orange)
                }
                
                // Show std dev if benchmark
                if let benchmark = result.benchmark {
                    VStack(alignment: .leading) {
                        HStack(spacing: 2) {
                            Image(systemName: "plusminus")
                                .font(.system(size: 8))
                            Text("Std Dev")
                                .font(.caption2)
                        }
                        .foregroundStyle(.purple)
                        Text(benchmark.formattedStandardDeviation)
                            .font(.caption)
                            .fontWeight(.semibold)
                            .foregroundStyle(.purple)
                    }
                }
                
                VStack(alignment: .leading) {
                    HStack(spacing: 2) {
                        Image(systemName: "network")
                            .font(.system(size: 8))
                        Text("API")
                            .font(.caption2)
                    }
                    .foregroundStyle(.blue)
                    Text(result.formattedApiTime)
                        .font(.caption)
                        .fontWeight(.semibold)
                        .foregroundStyle(.blue)
                }
                
                VStack(alignment: .leading) {
                    HStack(spacing: 2) {
                        Image(systemName: "sum")
                            .font(.system(size: 8))
                        Text("Total")
                            .font(.caption2)
                    }
                    .foregroundStyle(.secondary)
                    Text(result.formattedTotalTime)
                        .font(.caption)
                        .fontWeight(.semibold)
                }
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
    
    private func formatTime(_ seconds: TimeInterval) -> String {
        let hours = Int(seconds) / 3600
        let minutes = Int(seconds) % 3600 / 60
        
        if hours > 0 {
            return "\(hours)h \(minutes)m"
        } else {
            return "\(minutes) min"
        }
    }
}

struct AddLocationView: View {
    @Binding var customLocations: [Location]
    @Environment(\.dismiss) var dismiss
    
    @State private var locationName = ""
    @State private var latitude = ""
    @State private var longitude = ""
    @State private var address = ""
    
    var body: some View {
        NavigationStack {
            Form {
                Section("Location Details") {
                    TextField("Name", text: $locationName)
                    TextField("Latitude", text: $latitude)
                        .keyboardType(.decimalPad)
                    TextField("Longitude", text: $longitude)
                        .keyboardType(.decimalPad)
                    TextField("Address (optional)", text: $address)
                }
                
                Section {
                    Button("Add Location") {
                        addLocation()
                    }
                    .disabled(locationName.isEmpty || latitude.isEmpty || longitude.isEmpty)
                }
            }
            .navigationTitle("Add Location")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
            }
        }
    }
    
    private func addLocation() {
        guard let lat = Double(latitude),
              let lon = Double(longitude) else { return }
        
        let location = Location(
            latitude: lat,
            longitude: lon,
            name: locationName,
            address: address.isEmpty ? nil : address
        )
        
        customLocations.append(location)
        dismiss()
    }
}

#Preview {
    TestLabView(
        appleMapsProvider: AppleMapsProvider(),
        googleMapsProvider: GoogleMapsProvider()
    )
    .environmentObject(LocationManager())
}
