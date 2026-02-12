//
//  DashboardHomeView.swift
//  GeoFenceDemo
//
//  Created by Ramone Hayes on 2/12/26.
//

import SwiftUI

// MARK: - Dashboard Home View

struct DashboardHomeView: View {
    @ObservedObject var vm: SocialMediaViewModel
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    // Status Card
                    statusCard
                    
                    // Quick Stats
                    quickStats
                    
                    // Active Campaigns
                    activeCampaignsSection
                    
                    // Platform Overview
                    platformOverview
                    
                    // Recent Activity
                    recentActivitySection
                }
                .padding()
            }
            .navigationTitle("Social Media Ads")
        }
    }
    
    // MARK: - Status Card
    
    private var statusCard: some View {
        VStack(spacing: 12) {
            HStack {
                Image(systemName: vm.isMonitoring ? "antenna.radiowaves.left.and.right" : "antenna.radiowaves.left.and.right.slash")
                    .font(.title)
                    .foregroundStyle(vm.isMonitoring ? .green : .gray)
                
                VStack(alignment: .leading, spacing: 4) {
                    Text("Campaign Status")
                        .font(.headline)
                    Text(vm.statusText)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                
                Spacer()
                
                Button {
                    if vm.isMonitoring {
                        vm.stopMonitoringAllCampaigns()
                    } else {
                        vm.startMonitoringAllCampaigns()
                    }
                } label: {
                    Text(vm.isMonitoring ? "Stop" : "Start")
                        .font(.subheadline)
                        .bold()
                        .foregroundStyle(.white)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                        .background(vm.isMonitoring ? Color.red : Color.green)
                        .cornerRadius(8)
                }
            }
            
            if !vm.lastTrigger.isEmpty && vm.lastTrigger != "No triggers yet" {
                Divider()
                
                HStack {
                    Image(systemName: "location.fill")
                        .foregroundStyle(.purple)
                    Text(vm.lastTrigger)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(12)
    }
    
    // MARK: - Quick Stats
    
    private var quickStats: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 16) {
            QuickStatCard(
                title: "Total Spend",
                value: "$\(String(format: "%.2f", vm.totalBudgetSpent))",
                icon: "dollarsign.circle.fill",
                color: .green
            )
            
            QuickStatCard(
                title: "Impressions",
                value: formatNumber(vm.totalImpressions),
                icon: "eye.fill",
                color: .blue
            )
            
            QuickStatCard(
                title: "Clicks",
                value: "\(vm.totalClicks)",
                icon: "hand.tap.fill",
                color: .purple
            )
            
            QuickStatCard(
                title: "Conversions",
                value: "\(vm.totalConversions)",
                icon: "checkmark.circle.fill",
                color: .orange
            )
        }
    }
    
    // MARK: - Active Campaigns
    
    private var activeCampaignsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Active Campaigns")
                    .font(.title3)
                    .bold()
                
                Spacer()
                
                Text("\(vm.activeCampaignCount)")
                    .font(.title3)
                    .bold()
                    .foregroundStyle(.purple)
            }
            
            if vm.campaigns.filter({ $0.isActive }).isEmpty {
                Text("No active campaigns")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding()
            } else {
                ForEach(vm.campaigns.filter { $0.isActive }.prefix(3)) { campaign in
                    MiniCampaignCard(campaign: campaign, vm: vm)
                }
            }
        }
    }
    
    // MARK: - Platform Overview
    
    private var platformOverview: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Platforms")
                .font(.title3)
                .bold()
            
            let allPlatforms = Set(vm.campaigns.flatMap { $0.platforms })
            
            if allPlatforms.isEmpty {
                Text("No platforms configured")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding()
            } else {
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                    ForEach(Array(allPlatforms), id: \.self) { platform in
                        PlatformBadge(platform: platform)
                    }
                }
            }
        }
    }
    
    // MARK: - Recent Activity
    
    private var recentActivitySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Recent Activity")
                .font(.title3)
                .bold()
            
            if vm.triggers.isEmpty {
                Text("No recent activity")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding()
            } else {
                ForEach(vm.triggers.prefix(5)) { trigger in
                    CompactTriggerRow(trigger: trigger)
                }
            }
        }
    }
    
    // MARK: - Helper Functions
    
    private func formatNumber(_ number: Int) -> String {
        if number >= 1_000_000 {
            return String(format: "%.1fM", Double(number) / 1_000_000.0)
        } else if number >= 1_000 {
            return String(format: "%.1fK", Double(number) / 1_000.0)
        }
        return "\(number)"
    }
}

// MARK: - Supporting Views

struct QuickStatCard: View {
    let title: String
    let value: String
    let icon: String
    let color: Color
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: icon)
                    .foregroundStyle(color)
                Spacer()
            }
            
            Text(value)
                .font(.title2)
                .bold()
            
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(12)
    }
}

struct MiniCampaignCard: View {
    let campaign: SocialMediaCampaign
    @ObservedObject var vm: SocialMediaViewModel
    
    var body: some View {
        HStack(spacing: 12) {
            Circle()
                .fill(campaign.isActive ? Color.green : Color.gray)
                .frame(width: 8, height: 8)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(campaign.businessName)
                    .font(.subheadline)
                    .bold()
                
                HStack(spacing: 4) {
                    ForEach(campaign.platforms.prefix(3), id: \.self) { platform in
                        Image(systemName: platform.icon)
                            .font(.caption2)
                    }
                    if campaign.platforms.count > 3 {
                        Text("+\(campaign.platforms.count - 3)")
                            .font(.caption2)
                    }
                }
                .foregroundStyle(.purple)
            }
            
            Spacer()
            
            let performance = vm.getPerformance(for: campaign.id)
            VStack(alignment: .trailing, spacing: 2) {
                Text("$\(String(format: "%.0f", performance.totalSpend))")
                    .font(.caption)
                    .bold()
                Text("\(performance.impressions) imp")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(8)
    }
}

struct PlatformBadge: View {
    let platform: SocialPlatform
    
    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: platform.icon)
                .font(.title2)
                .foregroundStyle(colorFromHex(platform.color))
            
            Text(platform.rawValue)
                .font(.caption2)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(8)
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

struct CompactTriggerRow: View {
    let trigger: GeofenceTrigger
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: iconForTriggerType)
                .foregroundStyle(colorForTriggerType)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(trigger.campaignName)
                    .font(.caption)
                    .bold()
                Text(trigger.triggerType.rawValue)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            
            Spacer()
            
            Text(trigger.timestamp, style: .relative)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, 4)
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
}

#Preview {
    DashboardHomeView(vm: SocialMediaViewModel())
}
//```
//
//---
//
//## 📂 Updated File Structure
//```
//SocialMediaGeofenceApp/
//├── Models/
//│   └── SocialMediaModels.swift
//│
//├── Services/
//│   └── SocialMediaService.swift
//│
//├── ViewModels/
//│   ├── SocialMediaViewModel.swift
//│   └── LocationSearchViewModel.swift
//│
//├── Views/
//│   ├── SocialMediaDashboardView.swift        ← NEW (Tab wrapper)
//│   ├── DashboardHomeView.swift               ← File 5 (Dashboard content)
//│   ├── CampaignsManagementView.swift
//│   ├── CreateCampaignView.swift
//│   ├── PerformanceAnalyticsView.swift
//│   ├── ActivityLogView.swift
//│   ├── LocationSearchView.swift
//│   └── QuickCampaignCreatorView.swift
//│
//├── ContentView.swift
//└── Info.plist
