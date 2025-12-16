//
//  ContentView.swift
//  NavResearch
//
//  Created by Alex Gav on 09.10.2025.
//

import SwiftUI
import MapKit
import GoogleMaps
import Combine

struct ContentView: View {
    
    @State private var selectedTab = 0
    @StateObject private var locationManager = LocationManager()
    @StateObject private var appleMapsProvider = AppleMapsProvider()
    @StateObject private var googleMapsProvider: GoogleMapsProvider
    @StateObject private var settingsManager = SettingsManager.shared
    
    init() {
        let googleProvider = GoogleMapsProvider()
        _googleMapsProvider = StateObject(wrappedValue: googleProvider)
    }
    
    var body: some View {
        TabView(selection: $selectedTab) {
            HomeView()
                .tabItem {
                    Label("Home", systemImage: "house.fill")
                }
                .tag(0)
            
            AlgorithmsView()
                .tabItem {
                    Label("Algorithms", systemImage: "function")
                }
                .tag(1)
            
            ComparisonView(
                appleMapsProvider: appleMapsProvider,
                googleMapsProvider: googleMapsProvider
            )
            .tabItem {
                Label("Compare", systemImage: "chart.bar.fill")
            }
            .tag(2)
            
            TestLabView(
                appleMapsProvider: appleMapsProvider,
                googleMapsProvider: googleMapsProvider
            )
            .tabItem {
                Label("Test Lab", systemImage: "flask.fill")
            }
            .tag(3)
            
            HistoryView()
                .tabItem {
                    Label("History", systemImage: "clock.fill")
                }
                .tag(4)
            
            SettingsView()
                .tabItem {
                    Label("Settings", systemImage: "gearshape.fill")
                }
                .tag(5)
        }
        .environmentObject(locationManager)
    }
}

class LocationManager: NSObject, ObservableObject, CLLocationManagerDelegate {
    @Published var userLocation: CLLocationCoordinate2D?
    @Published var authorizationStatus: CLAuthorizationStatus = .notDetermined
    
    private let manager = CLLocationManager()
    
    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyBest
    }
    
    func requestLocationPermission() {
        manager.requestWhenInUseAuthorization()
    }
    
    func startUpdatingLocation() {
        manager.startUpdatingLocation()
    }
    
    func stopUpdatingLocation() {
        manager.stopUpdatingLocation()
    }
    
    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else { return }
        userLocation = location.coordinate
    }
    
    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        authorizationStatus = manager.authorizationStatus
        
        if authorizationStatus == .authorizedWhenInUse || authorizationStatus == .authorizedAlways {
            startUpdatingLocation()
        }
    }
}

#Preview {
    ContentView()
}
