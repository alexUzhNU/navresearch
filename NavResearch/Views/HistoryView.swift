//
//  HistoryView.swift
//  NavResearch
//
//  Created by Alex Gav on 05.12.2025.
//

import SwiftUI

struct HistoryView: View {
    
    @ObservedObject var historyManager = RunHistoryManager.shared
    @State private var showingExport = false
    @State private var exportText = ""
    @State private var selectedSession: RunSession?
    @State private var showingClearConfirmation = false
    
    var body: some View {
        NavigationStack {
            Group {
                if historyManager.sessions.isEmpty {
                    emptyStateView
                } else {
                    sessionsList
                }
            }
            .navigationTitle("Run History")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Menu {
                        Button(action: exportAll) {
                            Label("Export All", systemImage: "square.and.arrow.up")
                        }
                        
                        Button(action: printAll) {
                            Label("Print to Console", systemImage: "terminal")
                        }
                        
                        Divider()
                        
                        Button(role: .destructive, action: { showingClearConfirmation = true }) {
                            Label("Clear History", systemImage: "trash")
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }
                    .disabled(historyManager.sessions.isEmpty)
                }
            }
            .sheet(isPresented: $showingExport) {
                ExportView(text: exportText)
            }
            .sheet(item: $selectedSession) { session in
                SessionDetailView(session: session)
            }
            .alert("Clear History", isPresented: $showingClearConfirmation) {
                Button("Cancel", role: .cancel) { }
                Button("Clear All", role: .destructive) {
                    historyManager.clearHistory()
                }
            } message: {
                Text("Are you sure you want to delete all run history? This cannot be undone.")
            }
        }
    }
    
    private var emptyStateView: some View {
        VStack(spacing: 20) {
            Image(systemName: "clock.badge.questionmark")
                .font(.system(size: 60))
                .foregroundStyle(.secondary)
            
            Text("No Run History")
                .font(.title2)
                .fontWeight(.semibold)
            
            Text("Run algorithm comparisons or tests to see results here")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal)
        }
        .padding()
    }
    
    private var sessionsList: some View {
        List {
            // Summary section
            Section {
                HStack {
                    VStack(alignment: .leading) {
                        Text("\(historyManager.sessions.count)")
                            .font(.title)
                            .fontWeight(.bold)
                        Text("Total Runs")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    
                    Spacer()
                    
                    VStack(alignment: .center) {
                        Text("\(historyManager.sessions.filter { $0.runType == .comparison }.count)")
                            .font(.title2)
                            .fontWeight(.semibold)
                            .foregroundStyle(.blue)
                        Text("Comparisons")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    
                    Spacer()
                    
                    VStack(alignment: .trailing) {
                        Text("\(historyManager.sessions.filter { $0.runType == .testLab }.count)")
                            .font(.title2)
                            .fontWeight(.semibold)
                            .foregroundStyle(.orange)
                        Text("Test Lab")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(.vertical, 8)
            }
            
            // Sessions list
            Section("Recent Runs") {
                ForEach(historyManager.sessions) { session in
                    SessionRowView(session: session)
                        .contentShape(Rectangle())
                        .onTapGesture {
                            selectedSession = session
                        }
                }
                .onDelete(perform: deleteSessions)
            }
        }
    }
    
    private func deleteSessions(at offsets: IndexSet) {
        for index in offsets {
            historyManager.deleteSession(historyManager.sessions[index])
        }
    }
    
    private func exportAll() {
        exportText = historyManager.exportAsText()
        showingExport = true
    }
    
    private func printAll() {
        let text = historyManager.exportAsText()
        print("\n" + text)
    }
}

// MARK: - Session Row View
struct SessionRowView: View {
    let session: RunSession
    
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                // Run type badge
                Text(session.runType.rawValue)
                    .font(.caption)
                    .fontWeight(.medium)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 2)
                    .background(
                        Capsule().fill(session.runType == .comparison ? Color.blue.opacity(0.2) : Color.orange.opacity(0.2))
                    )
                    .foregroundStyle(session.runType == .comparison ? .blue : .orange)
                
                if session.isBenchmarkMode {
                    Image(systemName: "speedometer")
                        .font(.caption)
                        .foregroundStyle(.purple)
                }
                
                Spacer()
                
                Text(session.shortTimestamp)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            
            // Algorithms
            Text(session.algorithmsSummary)
                .font(.subheadline)
                .fontWeight(.medium)
            
            // Details
            HStack {
                Label(session.mapProvider, systemImage: "map")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                
                Spacer()
                
                Label("\(session.locationCount) locations", systemImage: "mappin")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            
            // Winner (for comparisons)
            if session.runType == .comparison, let winner = session.winner {
                HStack {
                    Image(systemName: "trophy.fill")
                        .foregroundStyle(.yellow)
                        .font(.caption)
                    Text(winner)
                        .font(.caption)
                        .fontWeight(.medium)
                }
            }
        }
        .padding(.vertical, 4)
    }
}

// MARK: - Session Detail View
struct SessionDetailView: View {
    let session: RunSession
    @Environment(\.dismiss) var dismiss
    @State private var showingExport = false
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    // Header
                    headerSection
                    
                    Divider()
                    
                    // Results
                    ForEach(session.results) { result in
                        resultCard(result)
                    }
                    
                    // Comparison summary
                    if session.runType == .comparison {
                        comparisonSection
                    }
                    
                    Divider()
                    
                    // Locations
                    locationsSection
                }
                .padding()
            }
            .navigationTitle("Run Details")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Done") { dismiss() }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        let text = RunHistoryManager.shared.formatSession(session)
                        print("\n--- Session Details ---\n\(text)")
                    } label: {
                        Image(systemName: "terminal")
                    }
                }
            }
        }
    }
    
    private var headerSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(session.runType.rawValue)
                    .font(.headline)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 4)
                    .background(
                        Capsule().fill(session.runType == .comparison ? Color.blue.opacity(0.2) : Color.orange.opacity(0.2))
                    )
                    .foregroundStyle(session.runType == .comparison ? .blue : .orange)
                
                Spacer()
                
                if session.isBenchmarkMode {
                    HStack(spacing: 4) {
                        Image(systemName: "speedometer")
                        Text("\(session.benchmarkIterations ?? 0) iterations")
                    }
                    .font(.caption)
                    .foregroundStyle(.purple)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(Color.purple.opacity(0.2)))
                }
            }
            
            Text(session.formattedTimestamp)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            
            HStack {
                Label(session.mapProvider, systemImage: "map")
                Spacer()
                Label(session.locationSetName, systemImage: "mappin.and.ellipse")
            }
            .font(.subheadline)
            .foregroundStyle(.secondary)
        }
    }
    
    private func resultCard(_ result: AlgorithmRunResult) -> some View {
        GroupBox {
            VStack(alignment: .leading, spacing: 12) {
                Text(result.algorithmType)
                    .font(.headline)
                
                LazyVGrid(columns: [
                    GridItem(.flexible()),
                    GridItem(.flexible())
                ], spacing: 12) {
                    metricView(title: "Distance", value: result.formattedDistance, icon: "arrow.triangle.swap", color: .green)
                    metricView(title: "Travel Time", value: String(format: "%.1fs", result.estimatedTime), icon: "car", color: .blue)
                    metricView(title: "Algorithm", value: result.formattedAlgorithmTime, icon: "cpu", color: .orange)
                    metricView(title: "API", value: result.formattedApiTime, icon: "network", color: .purple)
                }
                
                if result.hasBenchmark {
                    Divider()
                    
                    Text("Benchmark Details")
                        .font(.subheadline)
                        .fontWeight(.medium)
                    
                    LazyVGrid(columns: [
                        GridItem(.flexible()),
                        GridItem(.flexible())
                    ], spacing: 8) {
                        benchmarkMetric(title: "Std Dev", value: formatTime(result.benchmarkStdDev ?? 0))
                        benchmarkMetric(title: "CV", value: String(format: "%.1f%%", result.benchmarkCV ?? 0))
                        benchmarkMetric(title: "Min", value: formatTime(result.benchmarkMin ?? 0))
                        benchmarkMetric(title: "Max", value: formatTime(result.benchmarkMax ?? 0))
                    }
                }
            }
        }
    }
    
    private func metricView(title: String, value: String, icon: String, color: Color) -> some View {
        HStack {
            Image(systemName: icon)
                .foregroundStyle(color)
                .frame(width: 20)
            
            VStack(alignment: .leading) {
                Text(title)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(value)
                    .font(.subheadline)
                    .fontWeight(.medium)
            }
            
            Spacer()
        }
    }
    
    private func benchmarkMetric(title: String, value: String) -> some View {
        VStack(alignment: .leading) {
            Text(title)
                .font(.caption2)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.caption)
                .fontWeight(.medium)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
    
    @ViewBuilder
    private var comparisonSection: some View {
        if let diff = session.distanceDifference,
           let percent = session.distanceDifferencePercent {
            GroupBox {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Comparison")
                        .font(.headline)
                    
                    HStack {
                        Text("Distance Difference:")
                            .foregroundStyle(.secondary)
                        Spacer()
                        Text("\(formatDistance(diff)) (\(String(format: "%.1f", percent))%)")
                            .fontWeight(.medium)
                    }
                    .font(.subheadline)
                    
                    if let winner = session.winner {
                        HStack {
                            Image(systemName: "trophy.fill")
                                .foregroundStyle(.yellow)
                            Text("Winner: \(winner)")
                                .fontWeight(.medium)
                        }
                    }
                }
            }
        }
    }
    
    private var locationsSection: some View {
        GroupBox {
            VStack(alignment: .leading, spacing: 8) {
                Text("Locations (\(session.locationCount))")
                    .font(.headline)
                
                if let firstResult = session.results.first {
                    FlowLayout(spacing: 6) {
                        ForEach(firstResult.waypointNames.prefix(20), id: \.self) { name in
                            Text(name)
                                .font(.caption)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(Capsule().fill(Color.gray.opacity(0.2)))
                        }
                        
                        if firstResult.waypointNames.count > 20 {
                            Text("+\(firstResult.waypointNames.count - 20) more")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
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

struct ExportView: View {
    let text: String
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        NavigationStack {
            ScrollView {
                Text(text)
                    .font(.system(.caption, design: .monospaced))
                    .padding()
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .navigationTitle("Export")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Done") { dismiss() }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    ShareLink(item: text) {
                        Image(systemName: "square.and.arrow.up")
                    }
                }
            }
        }
    }
}

// MARK: - Flow Layout Helper
struct FlowLayout: Layout {
    var spacing: CGFloat = 8
    
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let result = FlowResult(in: proposal.width ?? 0, subviews: subviews, spacing: spacing)
        return CGSize(width: proposal.width ?? 0, height: result.height)
    }
    
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let result = FlowResult(in: bounds.width, subviews: subviews, spacing: spacing)
        for (index, subview) in subviews.enumerated() {
            let point = result.positions[index]
            subview.place(at: CGPoint(x: bounds.minX + point.x, y: bounds.minY + point.y), proposal: .unspecified)
        }
    }
    
    struct FlowResult {
        var positions: [CGPoint] = []
        var height: CGFloat = 0
        
        init(in width: CGFloat, subviews: Subviews, spacing: CGFloat) {
            var x: CGFloat = 0
            var y: CGFloat = 0
            var rowHeight: CGFloat = 0
            
            for subview in subviews {
                let size = subview.sizeThatFits(.unspecified)
                
                if x + size.width > width && x > 0 {
                    x = 0
                    y += rowHeight + spacing
                    rowHeight = 0
                }
                
                positions.append(CGPoint(x: x, y: y))
                rowHeight = max(rowHeight, size.height)
                x += size.width + spacing
            }
            
            height = y + rowHeight
        }
    }
}

#Preview {
    HistoryView()
}
