//
//  PerformanceAnalyticsView.swift
//  GeoFenceDemo
//
//  Created by Ramone Hayes on 2/12/26.
//

import SwiftUI

// MARK: - Performance Analytics View

struct PerformanceAnalyticsView: View {
    @ObservedObject var vm: SocialMediaViewModel
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    // Overall Performance
                    overallPerformanceSection
                    
                    // Platform Breakdown
                    platformBreakdownSection
                    
                    // Campaign Performance
                    campaignPerformanceSection
                    
                    // Metrics Comparison
                    metricsComparisonSection
                }
                .padding()
            }
            .navigationTitle("Analytics")
        }
    }
    
    // MARK: - Overall Performance
    
    private var overallPerformanceSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Overall Performance")
                .font(.title2)
                .bold()
            
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 16) {
                AnalyticsMetricCard(
                    title: "Total Spend",
                    value: "$\(String(format: "%.2f", vm.totalBudgetSpent))",
                    subtitle: "Across all campaigns",
                    icon: "dollarsign.circle.fill",
                    color: .green,
                    trend: nil
                )
                
                AnalyticsMetricCard(
                    title: "Impressions",
                    value: formatLargeNumber(vm.totalImpressions),
                    subtitle: "Total reach",
                    icon: "eye.fill",
                    color: .blue,
                    trend: nil
                )
                
                AnalyticsMetricCard(
                    title: "Clicks",
                    value: formatLargeNumber(vm.totalClicks),
                    subtitle: "\(String(format: "%.2f%%", vm.averageCTR)) CTR",
                    icon: "hand.tap.fill",
                    color: .purple,
                    trend: vm.averageCTR > 2.0 ? .up : nil
                )
                
                AnalyticsMetricCard(
                    title: "Conversions",
                    value: "\(vm.totalConversions)",
                    subtitle: "\(String(format: "%.2f%%", vm.averageConversionRate)) rate",
                    icon: "checkmark.circle.fill",
                    color: .orange,
                    trend: vm.averageConversionRate > 5.0 ? .up : nil
                )
            }
            
            // Key Metrics
            VStack(spacing: 12) {
                KeyMetricRow(
                    label: "Average CTR",
                    value: String(format: "%.2f%%", vm.averageCTR),
                    benchmark: "Industry: 1.5-3.0%",
                    isGood: vm.averageCTR >= 2.0
                )
                
                KeyMetricRow(
                    label: "Conversion Rate",
                    value: String(format: "%.2f%%", vm.averageConversionRate),
                    benchmark: "Industry: 3-7%",
                    isGood: vm.averageConversionRate >= 5.0
                )
                
                if vm.totalClicks > 0 {
                    let avgCPC = vm.totalBudgetSpent / Double(vm.totalClicks)
                    KeyMetricRow(
                        label: "Average CPC",
                        value: "$\(String(format: "%.2f", avgCPC))",
                        benchmark: "Target: < $1.00",
                        isGood: avgCPC < 1.0
                    )
                }
                
                if vm.totalImpressions > 0 {
                    let avgCPM = (vm.totalBudgetSpent / Double(vm.totalImpressions)) * 1000
                    KeyMetricRow(
                        label: "Average CPM",
                        value: "$\(String(format: "%.2f", avgCPM))",
                        benchmark: "Target: $3-10",
                        isGood: avgCPM >= 3.0 && avgCPM <= 10.0
                    )
                }
            }
            .padding()
            .background(Color(.systemGray6))
            .cornerRadius(12)
        }
    }
    
    // MARK: - Platform Breakdown
    
    private var platformBreakdownSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Platform Performance")
                .font(.title2)
                .bold()
            
            let allPlatforms = Set(vm.campaigns.flatMap { $0.platforms })
            
            if allPlatforms.isEmpty {
                Text("No active platforms")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding()
            } else {
                ForEach(Array(allPlatforms), id: \.self) { platform in
                    PlatformPerformanceCard(platform: platform, vm: vm)
                }
            }
        }
    }
    
    // MARK: - Campaign Performance
    
    private var campaignPerformanceSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Top Campaigns")
                .font(.title2)
                .bold()
            
            if vm.campaigns.isEmpty {
                ContentUnavailableView(
                    "No Campaigns",
                    systemImage: "chart.bar.xaxis",
                    description: Text("Create a campaign to see analytics")
                )
            } else {
                ForEach(vm.campaigns.sorted(by: {
                    vm.getPerformance(for: $0.id).totalSpend > vm.getPerformance(for: $1.id).totalSpend
                }).prefix(5)) { campaign in
                    CampaignPerformanceRow(campaign: campaign, vm: vm)
                }
            }
        }
    }
    
    // MARK: - Metrics Comparison
    
    private var metricsComparisonSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Campaign Comparison")
                .font(.title2)
                .bold()
            
            if vm.campaigns.count < 2 {
                Text("Need at least 2 campaigns to compare")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding()
            } else {
                VStack(spacing: 12) {
                    ForEach(vm.campaigns.prefix(3)) { campaign in
                        let performance = vm.getPerformance(for: campaign.id)
                        let maxSpend = vm.campaigns.map { vm.getPerformance(for: $0.id).totalSpend }.max() ?? 1
                        
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Text(campaign.businessName)
                                    .font(.subheadline)
                                    .bold()
                                Spacer()
                                Text("$\(String(format: "%.0f", performance.totalSpend))")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            
                            GeometryReader { geometry in
                                RoundedRectangle(cornerRadius: 4)
                                    .fill(Color.purple)
                                    .frame(width: CGFloat(performance.totalSpend / maxSpend) * geometry.size.width)
                                    .frame(height: 8)
                            }
                            .frame(height: 8)
                            
                            HStack(spacing: 12) {
                                Text("\(performance.impressions) imp")
                                    .font(.caption2)
                                Text("\(performance.clicks) clicks")
                                    .font(.caption2)
                                Text("\(String(format: "%.1f%%", performance.ctr)) CTR")
                                    .font(.caption2)
                            }
                            .foregroundStyle(.secondary)
                        }
                        .padding()
                        .background(Color(.systemGray6))
                        .cornerRadius(8)
                    }
                }
            }
        }
    }
    
    // MARK: - Helper Functions
    
    private func formatLargeNumber(_ number: Int) -> String {
        if number >= 1_000_000 {
            return String(format: "%.1fM", Double(number) / 1_000_000.0)
        } else if number >= 1_000 {
            return String(format: "%.1fK", Double(number) / 1_000.0)
        }
        return "\(number)"
    }
}

// MARK: - Supporting Views

struct AnalyticsMetricCard: View {
    let title: String
    let value: String
    let subtitle: String
    let icon: String
    let color: Color
    let trend: Trend?
    
    enum Trend {
        case up, down
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: icon)
                    .foregroundStyle(color)
                    .font(.title3)
                
                Spacer()
                
                if let trend = trend {
                    Image(systemName: trend == .up ? "arrow.up.right" : "arrow.down.right")
                        .foregroundStyle(trend == .up ? .green : .red)
                        .font(.caption)
                }
            }
            
            Text(value)
                .font(.title2)
                .bold()
            
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            
            Text(subtitle)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(12)
    }
}

struct KeyMetricRow: View {
    let label: String
    let value: String
    let benchmark: String
    let isGood: Bool
    
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(label)
                    .font(.subheadline)
                Text(benchmark)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            
            Spacer()
            
            HStack(spacing: 4) {
                Text(value)
                    .font(.subheadline)
                    .bold()
                
                Image(systemName: isGood ? "checkmark.circle.fill" : "exclamationmark.circle.fill")
                    .foregroundStyle(isGood ? .green : .orange)
                    .font(.caption)
            }
        }
    }
}

struct PlatformPerformanceCard: View {
    let platform: SocialPlatform
    @ObservedObject var vm: SocialMediaViewModel
    
    var body: some View {
        let campaignsUsingPlatform = vm.campaigns.filter { $0.platforms.contains(platform) }
        let totalImpressions = campaignsUsingPlatform.reduce(0) { $0 + vm.getPerformance(for: $1.id).impressions }
        let totalClicks = campaignsUsingPlatform.reduce(0) { $0 + vm.getPerformance(for: $1.id).clicks }
        let totalSpend = campaignsUsingPlatform.reduce(0.0) { $0 + vm.getPerformance(for: $1.id).totalSpend }
        let ctr = totalImpressions > 0 ? (Double(totalClicks) / Double(totalImpressions)) * 100 : 0
        
        return HStack(spacing: 16) {
            Image(systemName: platform.icon)
                .font(.title)
                .foregroundStyle(colorFromHex(platform.color))
                .frame(width: 50)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(platform.rawValue)
                    .font(.headline)
                
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Spend")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                        Text("$\(String(format: "%.0f", totalSpend))")
                            .font(.caption)
                            .bold()
                    }
                    
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Impressions")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                        Text("\(totalImpressions)")
                            .font(.caption)
                            .bold()
                    }
                    
                    VStack(alignment: .leading, spacing: 2) {
                        Text("CTR")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                        Text(String(format: "%.2f%%", ctr))
                            .font(.caption)
                            .bold()
                    }
                }
            }
            
            Spacer()
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(12)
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

struct CampaignPerformanceRow: View {
    let campaign: SocialMediaCampaign
    @ObservedObject var vm: SocialMediaViewModel
    
    var body: some View {
        let performance = vm.getPerformance(for: campaign.id)
        
        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(campaign.businessName)
                        .font(.subheadline)
                        .bold()
                    Text(campaign.name)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                
                Spacer()
                
                VStack(alignment: .trailing, spacing: 2) {
                    Text("$\(String(format: "%.2f", performance.totalSpend))")
                        .font(.subheadline)
                        .bold()
                    Text("spent")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
            
            HStack(spacing: 16) {
                MetricPill(label: "Imp", value: "\(performance.impressions)")
                MetricPill(label: "Clicks", value: "\(performance.clicks)")
                MetricPill(label: "Conv", value: "\(performance.conversions)")
                MetricPill(label: "CTR", value: String(format: "%.1f%%", performance.ctr))
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(12)
    }
}

struct MetricPill: View {
    let label: String
    let value: String
    
    var body: some View {
        VStack(spacing: 2) {
            Text(label)
                .font(.caption2)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.caption)
                .bold()
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(Color(.systemBackground))
        .cornerRadius(6)
    }
}

#Preview {
    PerformanceAnalyticsView(vm: SocialMediaViewModel())
}
