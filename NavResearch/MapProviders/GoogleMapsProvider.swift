//
//  GoogleMapsProvider.swift
//  NavResearch
//
//  Created by Alex Gav on 16.10.2025.
//


import Foundation
import GoogleMaps
import SwiftUI
import CoreLocation
import Combine

class GoogleMapsProvider: ObservableObject {
    
    @Published var routes: [GMSPath] = []
    @Published var isCalculating = false
    @Published var error: Error?
    
    private let apiKey: String = "AIzaSyApavtj1AHAs2j8sCB73Avt7edP5t5wT4I"
    
    init() {
        GMSServices.provideAPIKey(apiKey)
    }
    
    /// Calculate route using Google Directions API
    func calculateRoute(from start: Location, to destination: Location,
                       waypoints: [Location] = []) async -> Route? {
        isCalculating = true
        defer { isCalculating = false }
        
        let apiStartTime = CFAbsoluteTimeGetCurrent()
        
        let waypointsString = waypoints.map { "\($0.coordinate.latitude),\($0.coordinate.longitude)" }
            .joined(separator: "|")
        
        var components = URLComponents(string: "https://maps.googleapis.com/maps/api/directions/json")!
        components.queryItems = [
            URLQueryItem(name: "origin", value: "\(start.coordinate.latitude),\(start.coordinate.longitude)"),
            URLQueryItem(name: "destination", value: "\(destination.coordinate.latitude),\(destination.coordinate.longitude)"),
            URLQueryItem(name: "key", value: apiKey),
            URLQueryItem(name: "mode", value: "driving")
        ]
        
        if !waypoints.isEmpty {
            components.queryItems?.append(URLQueryItem(name: "waypoints", value: waypointsString))
        }
        
        guard let url = components.url else { return nil }
        
        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            let response = try JSONDecoder().decode(GoogleDirectionsResponse.self, from: data)
            
            if let route = response.routes.first {
                let waypoints = extractWaypoints(from: route, start: start, destination: destination)
                let path = GMSPath(fromEncodedPath: route.overviewPolyline.points)
                
                var collectedPaths: [GMSPath] = []
                if let path = path {
                    self.routes = [path]
                    collectedPaths.append(path)
                }
                
                let apiTime = CFAbsoluteTimeGetCurrent() - apiStartTime
                
                return Route(
                    waypoints: waypoints,
                    totalDistance: Double(route.legs.reduce(0) { $0 + $1.distance.value }),
                    estimatedTime: TimeInterval(route.legs.reduce(0) { $0 + $1.duration.value }),
                    algorithmUsed: .googleDefault,
                    mapProvider: .google,
                    algorithmTime: 0,
                    apiTime: apiTime,
                    gmsPaths: collectedPaths
                )
            }
        } catch {
            self.error = error
            print("Error calculating Google Maps route: \(error)")
        }
        
        return nil
    }
    
    /// Calculate optimized route for multiple waypoints
    func calculateOptimizedRoute(locations: [Location], optimize: Bool = false) async -> Route? {
        guard locations.count >= 2 else { return nil }
        
        let start = locations.first!
        let destination = locations.last!
        let waypoints = Array(locations.dropFirst().dropLast())
        
        if optimize {
            return await calculateOptimizedGoogleRoute(start: start, destination: destination, waypoints: waypoints)
        } else {
            return await calculateRoute(from: start, to: destination, waypoints: waypoints)
        }
    }
    
    /// Calculate route with Google's waypoint optimization
    private func calculateOptimizedGoogleRoute(start: Location, destination: Location,
                                              waypoints: [Location]) async -> Route? {
        let apiStartTime = CFAbsoluteTimeGetCurrent()
        
        let waypointsString = "optimize:true|" + waypoints.map { "\($0.coordinate.latitude),\($0.coordinate.longitude)" }
            .joined(separator: "|")
        
        var components = URLComponents(string: "https://maps.googleapis.com/maps/api/directions/json")!
        components.queryItems = [
            URLQueryItem(name: "origin", value: "\(start.coordinate.latitude),\(start.coordinate.longitude)"),
            URLQueryItem(name: "destination", value: "\(destination.coordinate.latitude),\(destination.coordinate.longitude)"),
            URLQueryItem(name: "waypoints", value: waypointsString),
            URLQueryItem(name: "key", value: apiKey),
            URLQueryItem(name: "mode", value: "driving")
        ]
        
        guard let url = components.url else { return nil }
        
        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            let response = try JSONDecoder().decode(GoogleDirectionsResponse.self, from: data)
            
            if let route = response.routes.first {
                let optimizedWaypoints = extractWaypoints(from: route, start: start, destination: destination)
                let path = GMSPath(fromEncodedPath: route.overviewPolyline.points)
                
                var collectedPaths: [GMSPath] = []
                if let path = path {
                    self.routes = [path]
                    collectedPaths.append(path)
                }
                
                let apiTime = CFAbsoluteTimeGetCurrent() - apiStartTime
                
                return Route(
                    waypoints: optimizedWaypoints,
                    totalDistance: Double(route.legs.reduce(0) { $0 + $1.distance.value }),
                    estimatedTime: TimeInterval(route.legs.reduce(0) { $0 + $1.duration.value }),
                    algorithmUsed: .googleDefault,
                    mapProvider: .google,
                    algorithmTime: 0,
                    apiTime: apiTime,
                    gmsPaths: collectedPaths
                )
            }
        } catch {
            self.error = error
            print("Error calculating optimized Google Maps route: \(error)")
        }
        
        return nil
    }
    
    /// Apply custom algorithm on Google Maps (single run - backward compatibility)
    func applyAlgorithm(_ algorithm: AlgorithmType, to locations: [Location]) async -> Route? {
        let result = await applyAlgorithm(algorithm, to: locations, benchmarkIterations: nil)
        return result.route
    }
    
    /// Apply custom algorithm on Google Maps with optional benchmarking
    func applyAlgorithm(_ algorithm: AlgorithmType, to locations: [Location], benchmarkIterations: Int?) async -> (route: Route?, benchmark: BenchmarkResult?) {
        var orderedLocations: [Location] = []
        var algorithmTime: TimeInterval = 0
        var benchmark: BenchmarkResult? = nil
        
        print("\n=== Google: \(algorithm.rawValue) ===")
        print("Input locations: \(locations.map { $0.name })")
        if let iterations = benchmarkIterations {
            print("Benchmark mode: \(iterations) iterations")
        }
        
        switch algorithm {
        case .tspCustom, .tsp3Opt, .tspLibrary, .greedyNearest:
            if let iterations = benchmarkIterations {
                // Benchmark mode with proper isolation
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
            } else {
                // Single run mode - use fresh copy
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
            }
            
        case .googleDefault:
            print("Using Google waypoint optimization (server-side)")
            let route = await calculateOptimizedRouteWithPaths(
                locations: locations,
                optimize: true,
                algorithm: .googleDefault,
                algorithmTime: 0,
                benchmark: nil
            )
            return (route, nil)
            
        case .appleDefault:
            return (nil, nil)
        }
        
        print("Ordered locations: \(orderedLocations.map { $0.name })")
        
        let route = await calculateOptimizedRouteWithPaths(
            locations: orderedLocations,
            optimize: false,
            algorithm: algorithm,
            algorithmTime: algorithmTime,
            benchmark: benchmark
        )
        
        return (route, benchmark)
    }
    
    /// Calculate optimized route and return with collected paths for display
    /// Public version for external use with pre-computed algorithm timing
    func calculateOptimizedRouteWithTiming(
        locations: [Location],
        optimize: Bool,
        algorithm: AlgorithmType,
        algorithmTime: TimeInterval,
        benchmark: BenchmarkResult?
    ) async -> Route? {
        return await calculateOptimizedRouteWithPaths(
            locations: locations,
            optimize: optimize,
            algorithm: algorithm,
            algorithmTime: algorithmTime,
            benchmark: benchmark
        )
    }
    
    /// Calculate optimized route and return with collected paths for display
    private func calculateOptimizedRouteWithPaths(locations: [Location], optimize: Bool, algorithm: AlgorithmType, algorithmTime: TimeInterval, benchmark: BenchmarkResult?) async -> Route? {
        guard locations.count >= 2 else { return nil }
        
        let apiStartTime = CFAbsoluteTimeGetCurrent()
        let start = locations.first!
        let destination = locations.last!
        let waypoints = Array(locations.dropFirst().dropLast())
        
        var waypointsString = ""
        if !waypoints.isEmpty {
            if optimize {
                waypointsString = "optimize:true|" + waypoints.map { "\($0.coordinate.latitude),\($0.coordinate.longitude)" }.joined(separator: "|")
            } else {
                waypointsString = waypoints.map { "\($0.coordinate.latitude),\($0.coordinate.longitude)" }.joined(separator: "|")
            }
        }
        
        var components = URLComponents(string: "https://maps.googleapis.com/maps/api/directions/json")!
        components.queryItems = [
            URLQueryItem(name: "origin", value: "\(start.coordinate.latitude),\(start.coordinate.longitude)"),
            URLQueryItem(name: "destination", value: "\(destination.coordinate.latitude),\(destination.coordinate.longitude)"),
            URLQueryItem(name: "key", value: apiKey),
            URLQueryItem(name: "mode", value: "driving")
        ]
        
        if !waypointsString.isEmpty {
            components.queryItems?.append(URLQueryItem(name: "waypoints", value: waypointsString))
        }
        
        guard let url = components.url else { return nil }
        
        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            let response = try JSONDecoder().decode(GoogleDirectionsResponse.self, from: data)
            
            if let route = response.routes.first {
                let extractedWaypoints = extractWaypoints(from: route, start: start, destination: destination)
                
                var collectedPaths: [GMSPath] = []
                if let overviewPath = GMSPath(fromEncodedPath: route.overviewPolyline.points) {
                    collectedPaths.append(overviewPath)
                }
                
                let apiTime = CFAbsoluteTimeGetCurrent() - apiStartTime
                let finalAlgorithmTime = benchmark?.average ?? algorithmTime
                
                return Route(
                    waypoints: extractedWaypoints,
                    totalDistance: Double(route.legs.reduce(0) { $0 + $1.distance.value }),
                    estimatedTime: TimeInterval(route.legs.reduce(0) { $0 + $1.duration.value }),
                    algorithmUsed: algorithm,
                    mapProvider: .google,
                    algorithmTime: finalAlgorithmTime,
                    apiTime: apiTime,
                    gmsPaths: collectedPaths
                )
            }
        } catch {
            self.error = error
            print("Error calculating Google Maps route: \(error)")
        }
        
        return nil
    }
    
    /// Extract waypoints from Google route
    private func extractWaypoints(from route: GoogleRoute, start: Location, destination: Location) -> [Location] {
        var waypoints: [Location] = [start]
        
        for (index, leg) in route.legs.enumerated() {
            if index < route.legs.count - 1 {
                let coordinate = CLLocationCoordinate2D(
                    latitude: leg.endLocation.lat,
                    longitude: leg.endLocation.lng
                )
                let location = Location(
                    coordinate: coordinate,
                    name: "Waypoint \(index + 1)",
                    address: leg.endAddress
                )
                waypoints.append(location)
            }
        }
        
        waypoints.append(destination)
        return waypoints
    }
}

// MARK: - Google Directions API Response Models
struct GoogleDirectionsResponse: Codable {
    let routes: [GoogleRoute]
    let status: String
    
    enum CodingKeys: String, CodingKey {
        case routes, status
    }
}

struct GoogleRoute: Codable {
    let legs: [GoogleRouteLeg]
    let overviewPolyline: GooglePolyline
    let waypointOrder: [Int]?
    
    enum CodingKeys: String, CodingKey {
        case legs
        case overviewPolyline = "overview_polyline"
        case waypointOrder = "waypoint_order"
    }
}

struct GoogleRouteLeg: Codable {
    let distance: GoogleDistance
    let duration: GoogleDuration
    let endAddress: String
    let endLocation: GoogleLocation
    let startAddress: String
    let startLocation: GoogleLocation
    
    enum CodingKeys: String, CodingKey {
        case distance, duration
        case endAddress = "end_address"
        case endLocation = "end_location"
        case startAddress = "start_address"
        case startLocation = "start_location"
    }
}

struct GoogleDistance: Codable {
    let text: String
    let value: Int // meters
}

struct GoogleDuration: Codable {
    let text: String
    let value: Int // seconds
}

struct GoogleLocation: Codable {
    let lat: Double
    let lng: Double
}

struct GooglePolyline: Codable {
    let points: String
}

// MARK: - SwiftUI View for Google Maps
struct GoogleMapView: UIViewRepresentable {
    let routes: [GMSPath]
    let locations: [Location]
    @Binding var camera: GMSCameraPosition
    
    func makeUIView(context: Context) -> GMSMapView {
        let mapView = GMSMapView()
        mapView.camera = camera
        mapView.delegate = context.coordinator
        mapView.isMyLocationEnabled = true
        return mapView
    }
    
    func updateUIView(_ mapView: GMSMapView, context: Context) {
        mapView.clear()
        
        for (index, location) in locations.enumerated() {
            let marker = GMSMarker()
            marker.position = location.coordinate
            marker.title = location.name
            marker.snippet = location.address
            
            if index == 0 {
                marker.icon = GMSMarker.markerImage(with: .systemGreen)
            } else if index == locations.count - 1 {
                marker.icon = GMSMarker.markerImage(with: .systemRed)
            } else {
                marker.icon = GMSMarker.markerImage(with: .systemBlue)
            }
            
            marker.map = mapView
        }
        
        for path in routes {
            let polyline = GMSPolyline(path: path)
            polyline.strokeColor = .systemBlue
            polyline.strokeWidth = 4.0
            polyline.map = mapView
        }
        
        if !locations.isEmpty {
            var bounds = GMSCoordinateBounds()
            for location in locations {
                bounds = bounds.includingCoordinate(location.coordinate)
            }
            
            let update = GMSCameraUpdate.fit(bounds, withPadding: 50)
            mapView.animate(with: update)
        }
    }
    
    func makeCoordinator() -> Coordinator {
        Coordinator()
    }
    
    class Coordinator: NSObject, GMSMapViewDelegate {
    }
}
