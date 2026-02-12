//
//  ActivityLogView.swift
//  GeoFenceDemo
//
//  Created by Ramone Hayes on 2/12/26.
//

import SwiftUI

// MARK: - Activity Log View

struct ActivityLogView: View {
    @ObservedObject var vm: SocialMediaViewModel
    @State private var filterPlatform: SocialPlatform?
    @State private var filterType: GeofenceTrigger.TriggerType?
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Filters
                if !vm.triggers.isEmpty {
                    filterBar
                }
                
                // Activity List
                if filteredTriggers.isEmpty {
                    ContentUnavailableView(
                        "No Activity Yet",
                        systemImage: "tray",
                        description: Text("Geofence triggers and ad deliveries will appear here")
                    )
                } else {
                    List {
                        ForEach(filteredTriggers) { trigger in
                            ActivityRow(trigger: trigger)
                        }
                    }
                    .listStyle(.plain)
                }
            }
            .navigationTitle("Activity Log")
            .toolbar {
                if !vm.triggers.isEmpty {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("Clear", role: .destructive) {
                            vm.clearTriggers()
                        }
                    }
                }
            }
        }
    }
    
    private var filterBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                // All filter
                FilterChip(
                    label: "All",
                    isSelected: filterPlatform == nil && filterType == nil
                ) {
                    filterPlatform = nil
                    filterType = nil
                }
                
                Divider()
                    .frame(height: 20)
                
                // Type filters
                ForEach([GeofenceTrigger.TriggerType.entered, .exited, .dwellTime, .frequentVisitor], id: \.self) { type in
                    FilterChip(
                        label: type.rawValue,
                        isSelected: filterType == type
                    ) {
                        filterType = filterType == type ? nil : type
                        filterPlatform = nil
                    }
                }
                
                Divider()
                    .frame(height: 20)
                
                // Platform filters
                let allPlatforms = Set(vm.triggers.flatMap { $0.platforms })
                ForEach(Array(allPlatforms), id: \.self) { platform in
                    FilterChip(
                        label: platform.rawValue,
                        isSelected: filterPlatform == platform
                    ) {
                        filterPlatform = filterPlatform == platform ? nil : platform
                        filterType = nil
                    }
                }
            }
            .padding(.horizontal)
            .padding(.vertical, 8)
        }
        .background(Color(.systemGray6))
    }
    
    private var filteredTriggers: [GeofenceTrigger] {
        var triggers = vm.triggers
        
        if let platform = filterPlatform {
            triggers = triggers.filter { $0.platforms.contains(platform) }
        }
        
        if let type = filterType {
            triggers = triggers.filter { $0.triggerType == type }
        }
        
        return triggers
    }
}

// MARK: - Activity Row

struct ActivityRow: View {
    let trigger: GeofenceTrigger
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // Header
            HStack {
                Image(systemName: iconForTriggerType)
                    .foregroundStyle(colorForTriggerType)
                    .font(.title3)
                    .frame(width: 30)
                
                VStack(alignment: .leading, spacing: 2) {
                    Text(trigger.campaignName)
                        .font(.headline)
                    
                    Text(trigger.triggerType.rawValue)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                
                Spacer()
                
                VStack(alignment: .trailing, spacing: 2) {
                    Text(trigger.timestamp, style: .time)
                        .font(.caption)
                    Text(trigger.timestamp, style: .date)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
            
            // Location
            HStack(spacing: 4) {
                Image(systemName: "mappin.circle.fill")
                    .font(.caption)
                Text(trigger.location.displayName)
                    .font(.caption)
            }
            .foregroundStyle(.secondary)
            
            // Platforms
            HStack(spacing: 8) {
                Text("Platforms:")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                
                HStack(spacing: 4) {
                    ForEach(trigger.platforms, id: \.self) { platform in
                        Image(systemName: platform.icon)
                            .font(.caption)
                            .foregroundStyle(colorFromHex(platform.color))
                    }
                }
            }
            
            // Status badges
            HStack(spacing: 8) {
                if trigger.adShown {
                    StatusBadge(text: "Ad Delivered", color: .green)
                }
                
                if trigger.userEngaged {
                    StatusBadge(text: "User Engaged", color: .blue)
                }
            }
        }
        .padding(.vertical, 8)
    }
    
    private var iconForTriggerType: String {
        switch trigger.triggerType {
        case .entered: return "location.fill"
        case .exited: return "location.slash.fill"
        case .dwellTime: return "clock.fill"
        case .frequentVisitor: return "arrow.clockwise"
        }
    }
    
    private var colorForTriggerType: Color {
        switch trigger.triggerType {
        case .entered: return .green
        case .exited: return .blue
        case .dwellTime: return .orange
        case .frequentVisitor: return .purple
        }
    }
    
    private func colorFromHex(_ hex: String) -> Color {
        let scanner = Scanner(string: hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted))
        var int: UInt64 = 0
        scanner.scanHexInt64(&int)
        let r = Double((int & 0xff0000) >> 16) / 255.0
        let g = Double((int & 0xff00) >> 8) / 255.0
        let b = Double(int & 0xff) / 255.0
        return Color(red: r, green: g, blue: b)
    }
}

// MARK: - Supporting Views

struct FilterChip: View {
    let label: String
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            Text(label)
                .font(.caption)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(isSelected ? Color.blue : Color(.systemGray5))
                .foregroundStyle(isSelected ? .white : .primary)
                .cornerRadius(16)
        }
    }
}

struct StatusBadge: View {
    let text: String
    let color: Color
    
    var body: some View {
        Text(text)
            .font(.caption2)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(color.opacity(0.2))
            .foregroundStyle(color)
            .cornerRadius(6)
    }
}

#Preview {
    ActivityLogView(vm: SocialMediaViewModel())
}
