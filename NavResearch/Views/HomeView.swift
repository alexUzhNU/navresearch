//
//  HomeView.swift
//  NavResearch
//
//  Created by Alex Gav on 17.10.2025.
//


import SwiftUI
import CoreLocation

struct HomeView: View {
    
    @EnvironmentObject var locationManager: LocationManager
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    // Header
                    VStack(spacing: 10) {
                        Image(systemName: "map.fill")
                            .font(.system(size: 60))
                            .foregroundStyle(.blue.gradient)
                        
                        Text("NavResearch")
                            .font(.largeTitle)
                            .fontWeight(.bold)
                        
                        Text("Navigation Algorithm Research Lab")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.top, 20)
                    
                    // App Description
                    GroupBox {
                        VStack(alignment: .leading, spacing: 12) {
                            Label("About This App", systemImage: "info.circle.fill")
                                .font(.headline)
                                .foregroundStyle(.blue)
                            
                            Text("This app is designed to test and compare different navigation algorithms on both Apple Maps and Google Maps platforms.")
                                .font(.body)
                                .foregroundStyle(.secondary)
                            
                            Text("Compare built-in algorithms with custom implementations to understand performance differences and optimization strategies.")
                                .font(.body)
                                .foregroundStyle(.secondary)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .padding(.horizontal)
                    
                    // Features
                    GroupBox {
                        VStack(alignment: .leading, spacing: 15) {
                            Label("Key Features", systemImage: "star.fill")
                                .font(.headline)
                                .foregroundStyle(.orange)
                            
                            FeatureRow(
                                icon: "function",
                                title: "Multiple Algorithms",
                                description: "TSP, Greedy implementations"
                            )
                            
                            FeatureRow(
                                icon: "map",
                                title: "Dual Map Support",
                                description: "Apple Maps & Google Maps"
                            )
                            
                            FeatureRow(
                                icon: "chart.bar",
                                title: "Performance Comparison",
                                description: "Compare algorithm efficiency"
                            )
                            
                            FeatureRow(
                                icon: "flask",
                                title: "Test Lab",
                                description: "Custom testing scenarios"
                            )
                        }
                    }
                    .padding(.horizontal)
                    
                    // Location Status
                    GroupBox {
                        VStack(alignment: .leading, spacing: 12) {
                            Label("Location Services", systemImage: "location.fill")
                                .font(.headline)
                                .foregroundStyle(.green)
                            
                            HStack {
                                Text("Status:")
                                    .foregroundStyle(.secondary)
                                
                                Text(locationStatusText)
                                    .fontWeight(.medium)
                                    .foregroundStyle(locationStatusColor)
                                
                                Spacer()
                                
                                if locationManager.authorizationStatus == .notDetermined {
                                    Button("Enable") {
                                        locationManager.requestLocationPermission()
                                    }
                                    .buttonStyle(.bordered)
                                }
                            }
                            
                            if let location = locationManager.userLocation {
                                HStack {
                                    Text("Current Location:")
                                        .foregroundStyle(.secondary)
                                    Text(String(format: "%.4f, %.4f", location.latitude, location.longitude))
                                        .font(.system(.body, design: .monospaced))
                                }
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .padding(.horizontal)
                    
                    Spacer(minLength: 20)
                }
            }
            .navigationTitle("NavResearch")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
    
    private var locationStatusText: String {
        switch locationManager.authorizationStatus {
        case .notDetermined:
            return "Not Determined"
        case .restricted:
            return "Restricted"
        case .denied:
            return "Denied"
        case .authorizedAlways:
            return "Always Authorized"
        case .authorizedWhenInUse:
            return "Authorized When In Use"
        @unknown default:
            return "Unknown"
        }
    }
    
    private var locationStatusColor: Color {
        switch locationManager.authorizationStatus {
        case .authorizedAlways, .authorizedWhenInUse:
            return .green
        case .denied, .restricted:
            return .red
        case .notDetermined:
            return .orange
        @unknown default:
            return .gray
        }
    }
}

struct FeatureRow: View {
    let icon: String
    let title: String
    let description: String
    
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(.blue)
                .frame(width: 30)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.subheadline)
                    .fontWeight(.semibold)
                
                Text(description)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            
            Spacer()
        }
    }
}

#Preview {
    HomeView()
        .environmentObject(LocationManager())
}
