//
//  AppleMapsProvider.swift
//  NavResearch
//
//  Created by Alex Gav on 15.10.2025.
//

import Foundation
import MapKit
import SwiftUI
import Combine

/// Wrapper for Apple Maps functionality
class AppleMapsProvider: NSObject, ObservableObject {
    
    @Published var routes: [MKRoute] = []
    @Published var isCalculating = false
    @Published var error: Error?
    @Published var isRateLimited = false
    @Published var rateLimitResetTime: Int = 0
    
    private var requestCount = 0
    private var windowStart = Date()
    private let maxRequestsPerMinute = 48 // Leave buffer below Apple's 50 limit
    
    /// Check if we should throttle requests
    private func shouldThrottle() -> Bool {
        let now = Date()
        let elapsed = now.timeIntervalSince(windowStart)
        
        // Reset window after 60 seconds
        if elapsed >= 60 {
            windowStart = now
            requestCount = 0
            isRateLimited = false
            return false
        }
        
        // Check if we're at the limit
        if requestCount >= maxRequestsPerMinute {
            isRateLimited = true
            rateLimitResetTime = Int(60 - elapsed)
            return true
        }
        
        return false
    }
    
    /// Get seconds until rate limit resets
    func getSecondsUntilReset() -> Int {
        let elapsed = Date().timeIntervalSince(windowStart)
        if elapsed >= 60 {
            return 0
        }
        return max(0, Int(60 - elapsed))
    }
    
    /// Wait for rate limit to reset
    func waitForRateLimitReset() async {
        let waitTime = getSecondsUntilReset()
        if waitTime > 0 {
            print("⏳ Waiting \(waitTime)s for rate limit reset...")
            try? await Task.sleep(nanoseconds: UInt64(waitTime + 1) * 1_000_000_000)
            // Reset the window
            windowStart = Date()
            requestCount = 0
            isRateLimited = false
            print("✅ Rate limit reset, continuing...")
        }
    }
    
    /// Check remaining requests in current window
    func getRemainingRequests() -> Int {
        let elapsed = Date().timeIntervalSince(windowStart)
        if elapsed >= 60 {
            return maxRequestsPerMinute
        }
        return max(0, maxRequestsPerMinute - requestCount)
    }
    
    /// Increment request counter
    private func trackRequest() {
        requestCount += 1
    }
    
    /// Calculate route using Apple Maps default routing
    func calculateRoute(from start: Location, to destination: Location,
                       waypoints: [Location] = []) async -> Route? {
        // Check rate limit - wait if needed
        if shouldThrottle() {
            await waitForRateLimitReset()
        }
        
        isCalculating = true
        defer { isCalculating = false }
        
        trackRequest()
        
        let apiStartTime = CFAbsoluteTimeGetCurrent()
        
        let request = MKDirections.Request()
        request.source = MKMapItem(placemark: MKPlacemark(coordinate: start.coordinate))
        request.destination = MKMapItem(placemark: MKPlacemark(coordinate: destination.coordinate))
        request.requestsAlternateRoutes = false
        request.transportType = .automobile
        
        let directions = MKDirections(request: request)
        
        do {
            let response = try await directions.calculate()
            
            if let route = response.routes.first {
                self.routes = [route]
                
                let waypoints = extractWaypoints(from: route, start: start, destination: destination)
                let apiTime = CFAbsoluteTimeGetCurrent() - apiStartTime
                
                return Route(
                    waypoints: waypoints,
                    totalDistance: route.distance,
                    estimatedTime: route.expectedTravelTime,
                    algorithmUsed: .appleDefault,
                    mapProvider: .apple,
                    algorithmTime: 0,
                    apiTime: apiTime,
                    mkRoutes: [route]
                )
            }
        } catch {
            self.error = error
            print("Error calculating Apple Maps route: \(error)")
        }
        
        return nil
    }
    
    /// Calculate optimized route for multiple waypoints using Apple's routing
    func calculateOptimizedRoute(locations: [Location], algorithm: AlgorithmType = .appleDefault, algorithmTime: TimeInterval = 0, benchmark: BenchmarkResult? = nil) async -> Route? {
        guard locations.count >= 2 else { return nil }
        
        // Check rate limit before starting - wait if needed
        if shouldThrottle() {
            await waitForRateLimitReset()
        }
        
        let apiStartTime = CFAbsoluteTimeGetCurrent()
        var fullRoute: [Location] = []
        var totalDistance: Double = 0
        var totalTime: TimeInterval = 0
        var collectedMKRoutes: [MKRoute] = []
        
        for i in 0..<(locations.count - 1) {
            // Check rate limit for each segment - wait if needed
            if shouldThrottle() {
                await waitForRateLimitReset()
            }
            
            trackRequest()
            
            let request = MKDirections.Request()
            request.source = MKMapItem(placemark: MKPlacemark(coordinate: locations[i].coordinate))
            request.destination = MKMapItem(placemark: MKPlacemark(coordinate: locations[i + 1].coordinate))
            request.requestsAlternateRoutes = false
            request.transportType = .automobile
            
            let directions = MKDirections(request: request)
            
            do {
                let response = try await directions.calculate()
                
                if let mkRoute = response.routes.first {
                    collectedMKRoutes.append(mkRoute)
                    
                    let waypoints = extractWaypoints(from: mkRoute, start: locations[i], destination: locations[i + 1])
                    if i == 0 {
                        fullRoute.append(contentsOf: waypoints)
                    } else {
                        fullRoute.append(contentsOf: waypoints.dropFirst())
                    }
                    
                    totalDistance += mkRoute.distance
                    totalTime += mkRoute.expectedTravelTime
                }
            } catch {
                print("Error calculating segment \(i): \(error)")
            }
        }
        
        let apiTime = CFAbsoluteTimeGetCurrent() - apiStartTime
        
        // Use benchmark average if available, otherwise use single measurement
        let finalAlgorithmTime = benchmark?.average ?? algorithmTime
        
        return Route(
            waypoints: fullRoute,
            totalDistance: totalDistance,
            estimatedTime: totalTime,
            algorithmUsed: algorithm,
            mapProvider: .apple,
            algorithmTime: finalAlgorithmTime,
            apiTime: apiTime,
            mkRoutes: collectedMKRoutes
        )
    }
    
    /// Apply custom algorithm on Apple Maps (single run - backward compatibility)
    func applyAlgorithm(_ algorithm: AlgorithmType, to locations: [Location]) async -> Route? {
        let result = await applyAlgorithm(algorithm, to: locations, benchmarkIterations: nil)
        return result.route
    }
    
    /// Apply custom algorithm on Apple Maps with optional benchmarking
    /// - Parameters:
    ///   - algorithm: Algorithm to use
    ///   - locations: Locations to route
    ///   - benchmarkIterations: If provided, run algorithm this many times and use average
    /// - Returns: Route with timing data, and optionally benchmark result
    func applyAlgorithm(_ algorithm: AlgorithmType, to locations: [Location], benchmarkIterations: Int?) async -> (route: Route?, benchmark: BenchmarkResult?) {
        var orderedLocations: [Location] = []
        var algorithmTime: TimeInterval = 0
        var benchmark: BenchmarkResult? = nil
        
        print("\n=== \(algorithm.rawValue) ===")
        print("Input locations: \(locations.map { $0.name })")
        if let iterations = benchmarkIterations {
            print("Benchmark mode: \(iterations) iterations")
        }
        
        switch algorithm {
        case .tspCustom, .tsp3Opt, .tspLibrary, .greedyNearest:
            if let iterations = benchmarkIterations {
                // Benchmark mode: run multiple times with proper isolation
                let result = BenchmarkUtility.benchmarkTSP(
                    algorithm: algorithm,
                    locations: locations,
                    iterations: iterations
                )
                orderedLocations = result.orderedLocations
                benchmark = result.benchmark
                algorithmTime = result.benchmark.average
                
                print("Benchmark results:")
                print("  Average: \(result.benchmark.formattedAverage)")
                print("  Std Dev: \(result.benchmark.formattedStandardDeviation)")
                print("  Range: \(result.benchmark.formattedRange)")
                print("  CV: \(result.benchmark.formattedCoefficientOfVariation)")
            } else {
                // Single run mode - still use fresh copy to be consistent
                let freshLocations = locations.map { location in
                    Location(
                        latitude: location.coordinate.latitude,
                        longitude: location.coordinate.longitude,
                        name: location.name,
                        address: location.address
                    )
                }
                
                let start = CFAbsoluteTimeGetCurrent()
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
                    break
                }
                algorithmTime = CFAbsoluteTimeGetCurrent() - start
                print("Single run time: \(formatTime(algorithmTime))")
            }
            
        case .appleDefault:
            print("Using original order (Apple Default)")
            let route = await calculateOptimizedRoute(locations: locations, algorithm: .appleDefault, algorithmTime: 0)
            return (route, nil)
            
        case .googleDefault:
            return (nil, nil)
        }
        
        print("Ordered locations: \(orderedLocations.map { $0.name })")
        
        let route = await calculateOptimizedRoute(
            locations: orderedLocations,
            algorithm: algorithm,
            algorithmTime: algorithmTime,
            benchmark: benchmark
        )
        
        return (route, benchmark)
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
    
    private func calculateStraightLineDistance(_ locations: [Location]) -> Double {
        guard locations.count > 1 else { return 0 }
        var total: Double = 0
        for i in 0..<(locations.count - 1) {
            total += locations[i].distance(to: locations[i + 1])
        }
        return total
    }
    
    private func extractWaypoints(from route: MKRoute, start: Location, destination: Location) -> [Location] {
        var waypoints: [Location] = [start]
        
        let pointCount = route.polyline.pointCount
        let points = route.polyline.points()
        let sampleInterval = max(1, pointCount / 20)
        
        for i in stride(from: sampleInterval, to: pointCount - 1, by: sampleInterval) {
            let mapPoint = points[i]
            let coordinate = mapPoint.coordinate
            let location = Location(
                coordinate: coordinate,
                name: "Waypoint \(i / sampleInterval)",
                address: nil
            )
            waypoints.append(location)
        }
        
        waypoints.append(destination)
        return waypoints
    }
}

struct AppleMapView: UIViewRepresentable {
    let routes: [MKRoute]
    let locations: [Location]
    @Binding var region: MKCoordinateRegion
    
    func makeUIView(context: Context) -> MKMapView {
        let mapView = MKMapView()
        mapView.delegate = context.coordinator
        mapView.showsUserLocation = true
        mapView.mapType = .standard
        return mapView
    }
    
    func updateUIView(_ mapView: MKMapView, context: Context) {
        mapView.setRegion(region, animated: true)
        
        mapView.removeOverlays(mapView.overlays)
        mapView.removeAnnotations(mapView.annotations)
        
        for location in locations {
            let annotation = MKPointAnnotation()
            annotation.coordinate = location.coordinate
            annotation.title = location.name
            annotation.subtitle = location.address
            mapView.addAnnotation(annotation)
        }
        
        for route in routes {
            mapView.addOverlay(route.polyline, level: .aboveRoads)
        }
        
        if !locations.isEmpty {
            let annotations = mapView.annotations
            mapView.showAnnotations(annotations, animated: true)
        }
    }
    
    func makeCoordinator() -> Coordinator {
        Coordinator()
    }
    
    class Coordinator: NSObject, MKMapViewDelegate {
        func mapView(_ mapView: MKMapView, rendererFor overlay: MKOverlay) -> MKOverlayRenderer {
            if let polyline = overlay as? MKPolyline {
                let renderer = MKPolylineRenderer(polyline: polyline)
                renderer.strokeColor = .systemBlue
                renderer.lineWidth = 4
                return renderer
            }
            return MKOverlayRenderer(overlay: overlay)
        }
        
        func mapView(_ mapView: MKMapView, viewFor annotation: MKAnnotation) -> MKAnnotationView? {
            if annotation is MKUserLocation {
                return nil
            }
            
            let identifier = "LocationPin"
            var annotationView = mapView.dequeueReusableAnnotationView(withIdentifier: identifier) as? MKMarkerAnnotationView
            
            if annotationView == nil {
                annotationView = MKMarkerAnnotationView(annotation: annotation, reuseIdentifier: identifier)
                annotationView?.canShowCallout = true
                annotationView?.markerTintColor = .systemRed
            } else {
                annotationView?.annotation = annotation
            }
            
            return annotationView
        }
    }
}
