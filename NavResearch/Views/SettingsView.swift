//
//  SettingsView.swift
//  NavResearch
//
//  Created by Alex Gav on 06.11.2025.
//


import SwiftUI
import Combine

struct SettingsView: View {
    @AppStorage("preferredMapProvider") private var preferredMapProvider: String = MapProvider.apple.rawValue
    @AppStorage("showDebugInfo") private var showDebugInfo = false
    @AppStorage("defaultAlgorithm") private var defaultAlgorithm: String = AlgorithmType.tspCustom.rawValue
    
    @State private var showingAPIKeyAlert = false
    @State private var showingResetAlert = false
    
    var body: some View {
        NavigationStack {
            Form {
                // Preferences
                Section {
                    // Preferred Map Provider
                    Picker("Default Map Provider", selection: $preferredMapProvider) {
                        ForEach(MapProvider.allCases, id: \.rawValue) { provider in
                            Text(provider.rawValue).tag(provider.rawValue)
                        }
                    }
                    
                    // Default Algorithm
                    Picker("Default Algorithm", selection: $defaultAlgorithm) {
                        ForEach(AlgorithmType.allCases, id: \.rawValue) { algorithm in
                            Text(algorithm.rawValue).tag(algorithm.rawValue)
                        }
                    }
                    
                    // Debug Mode
                    Toggle("Show Debug Information", isOn: $showDebugInfo)
                } header: {
                    Label("Preferences", systemImage: "gearshape")
                } footer: {
                    Text("These settings affect the default behavior of the app.")
                        .font(.caption)
                }
                
                // App Information
                Section {
                    HStack {
                        Text("Version")
                        Spacer()
                        Text("1.0.0")
                            .foregroundStyle(.secondary)
                    }
                    
                    HStack {
                        Text("Build")
                        Spacer()
                        Text("1")
                            .foregroundStyle(.secondary)
                    }
                } header: {
                    Label("About", systemImage: "info.circle")
                }
                
                // Data Management
                Section {
                    Button("Clear Test Results") {
                        clearTestResults()
                    }
                    .foregroundStyle(.orange)
                    
                    Button("Reset to Defaults") {
                        showingResetAlert = true
                    }
                    .foregroundStyle(.red)
                } header: {
                    Label("Data Management", systemImage: "folder")
                } footer: {
                    Text("These actions cannot be undone.")
                        .font(.caption)
                        .foregroundStyle(.red)
                }
                
                // Developer Options
                if showDebugInfo {
                    Section {
                        HStack {
                            Text("Cache Size")
                            Spacer()
                            Text("0 MB")
                                .foregroundStyle(.secondary)
                        }
                        
                        Button("Clear Cache") {
                            clearCache()
                        }
                        
                        Button("Export Debug Log") {
                            exportDebugLog()
                        }
                    } header: {
                        Label("Developer Options", systemImage: "hammer")
                    }
                }
            }
            .navigationTitle("Settings")
            .alert("Google Maps API Key", isPresented: $showingAPIKeyAlert) {
                Button("OK") { }
            } message: {
                Text("""
                To get a Google Maps API key:
                1. Go to Google Cloud Console
                2. Create a new project or select existing
                3. Enable Maps SDK for iOS
                4. Enable Directions API
                5. Create credentials (API Key)
                6. Restrict the key to your app's bundle ID
                """)
            }
            .alert("Reset to Defaults?", isPresented: $showingResetAlert) {
                Button("Cancel", role: .cancel) { }
                Button("Reset", role: .destructive) {
                    resetToDefaults()
                }
            } message: {
                Text("This will reset all settings to their default values. Your API key will be preserved.")
            }
        }
    }
    
    private func clearTestResults() {
        // In a real app, this would clear stored test results
        print("Clearing test results...")
    }
    
    private func clearCache() {
        // Clear map cache and temporary data
        print("Clearing cache...")
    }
    
    private func exportDebugLog() {
        // Export debug information
        print("Exporting debug log...")
    }
    
    private func resetToDefaults() {
        preferredMapProvider = MapProvider.apple.rawValue
        showDebugInfo = false
        defaultAlgorithm = AlgorithmType.tspCustom.rawValue
    }
}

// Settings Manager for global access
class SettingsManager: ObservableObject {
    static let shared = SettingsManager()
    
    @AppStorage("preferredMapProvider") var preferredMapProvider: String = MapProvider.apple.rawValue
    @AppStorage("showDebugInfo") var showDebugInfo = false
    @AppStorage("defaultAlgorithm") var defaultAlgorithm: String = AlgorithmType.tspCustom.rawValue
    
    private init() {}
    
    var currentMapProvider: MapProvider {
        MapProvider(rawValue: preferredMapProvider) ?? .apple
    }
    
    var currentDefaultAlgorithm: AlgorithmType {
        AlgorithmType(rawValue: defaultAlgorithm) ?? .tspCustom
    }
}

#Preview {
    SettingsView()
}
