//
//  CampaignManagmentView.swift
//  GeoFenceDemo
//
//  Created by Ramone Hayes on 2/12/26.
//

import SwiftUI
import MapKit

// MARK: - Campaigns Management View

struct CampaignsManagementView: View {
    @ObservedObject var vm: SocialMediaViewModel
    @State private var showingCreateCampaign = false
    @State private var showingLocationSearch = false
    @State private var region = MKCoordinateRegion(
        center: CLLocationCoordinate2D(latitude: 32.715, longitude: -117.16),
        span: MKCoordinateSpan(latitudeDelta: 0.05, longitudeDelta: 0.05)
    )
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Map View
                Map(coordinateRegion: $region, annotationItems: vm.campaigns) { campaign in
                    MapAnnotation(coordinate: CLLocationCoordinate2D(
                        latitude: campaign.targetLocation.latitude,
                        longitude: campaign.targetLocation.longitude
                    )) {
                        CampaignMapPin(campaign: campaign)
                    }
                }
                .frame(height: 250)
                
                // Campaign List
                List {
                    ForEach(vm.campaigns) { campaign in
                        CampaignListRow(campaign: campaign, vm: vm)
                    }
                    .onDelete(perform: deleteCampaigns)
                }
            }
            .navigationTitle("Campaigns")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        showingLocationSearch = true
                    } label: {
                        Label("Search Location", systemImage: "magnifyingglass")
                    }
                }
                
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showingCreateCampaign = true
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.title3)
                    }
                }
            }
            .sheet(isPresented: $showingLocationSearch) {
                LocationSearchView(vm: vm)
            }
            .sheet(isPresented: $showingCreateCampaign) {
                CreateCampaignView(vm: vm)
            }
        }
    }
    
    private func deleteCampaigns(at offsets: IndexSet) {
        for index in offsets {
            let campaign = vm.campaigns[index]
            vm.removeCampaign(campaign)
        }
    }
}

// MARK: - Campaign Map Pin

struct CampaignMapPin: View {
    let campaign: SocialMediaCampaign
    
    var body: some View {
        VStack(spacing: 2) {
            Image(systemName: "mappin.circle.fill")
                .font(.title)
                .foregroundStyle(campaign.isActive ? .green : .gray)
            
            Text(campaign.businessName)
                .font(.caption2)
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(.white)
                .cornerRadius(4)
                .shadow(radius: 2)
        }
    }
}

// MARK: - Campaign List Row

struct CampaignListRow: View {
    let campaign: SocialMediaCampaign
    @ObservedObject var vm: SocialMediaViewModel
    @State private var showingDetail = false
    
    var body: some View {
        Button {
            showingDetail = true
        } label: {
            HStack(spacing: 12) {
                // Status Indicator
                Circle()
                    .fill(campaign.isActive ? Color.green : Color.gray)
                    .frame(width: 12, height: 12)
                
                VStack(alignment: .leading, spacing: 4) {
                    Text(campaign.businessName)
                        .font(.headline)
                        .foregroundStyle(.primary)
                    
                    Text(campaign.name)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    
                    HStack(spacing: 8) {
                        // Platforms
                        HStack(spacing: 2) {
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
                        
                        Divider()
                            .frame(height: 12)
                        
                        // Budget
                        Text(campaign.budget.budgetDisplay)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                
                Spacer()
                
                // Performance
                let performance = vm.getPerformance(for: campaign.id)
                VStack(alignment: .trailing, spacing: 2) {
                    Text("$\(String(format: "%.0f", performance.totalSpend))")
                        .font(.subheadline)
                        .bold()
                    Text("\(performance.impressions) imp")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .sheet(isPresented: $showingDetail) {
            CampaignDetailView(campaign: campaign, vm: vm)
        }
    }
}

// MARK: - Campaign Detail View

struct CampaignDetailView: View {
    let campaign: SocialMediaCampaign
    @ObservedObject var vm: SocialMediaViewModel
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    // Header
                    campaignHeader
                    
                    // Ad Content
                    adContentSection
                    
                    // Targeting
                    targetingSection
                    
                    // Budget
                    budgetSection
                    
                    // Schedule
                    scheduleSection
                    
                    // Performance
                    performanceSection
                }
                .padding()
            }
            .navigationTitle("Campaign Details")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Close") {
                        dismiss()
                    }
                }
                
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        vm.toggleCampaignStatus(campaign.id)
                    } label: {
                        Text(campaign.isActive ? "Pause" : "Activate")
                            .foregroundStyle(campaign.isActive ? .red : .green)
                    }
                }
            }
        }
    }
    
    private var campaignHeader: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(campaign.businessName)
                        .font(.title2)
                        .bold()
                    
                    Text(campaign.name)
                        .font(.title3)
                        .foregroundStyle(.secondary)
                }
                
                Spacer()
                
                VStack(alignment: .trailing, spacing: 4) {
                    HStack(spacing: 4) {
                        Circle()
                            .fill(campaign.isActive ? Color.green : Color.gray)
                            .frame(width: 8, height: 8)
                        Text(campaign.isActive ? "Active" : "Paused")
                            .font(.caption)
                    }
                    
                    Text("Created \(campaign.createdDate, style: .date)")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
            
            Divider()
            
            Label(campaign.targetLocation.displayName, systemImage: "mappin.circle.fill")
                .font(.subheadline)
                .foregroundStyle(.purple)
            
            Label("\(Int(campaign.radius))m radius", systemImage: "circle.dashed")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(12)
    }
    
    private var adContentSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Ad Creative")
                .font(.headline)
            
            VStack(alignment: .leading, spacing: 8) {
                Text(campaign.adContent.headline)
                    .font(.title3)
                    .bold()
                
                Text(campaign.adContent.bodyText)
                    .font(.body)
                
                HStack {
                    Label(campaign.adContent.callToAction.rawValue, systemImage: "hand.tap.fill")
                        .font(.subheadline)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(Color.blue)
                        .foregroundStyle(.white)
                        .cornerRadius(8)
                    
                    Spacer()
                }
                
                if let offer = campaign.adContent.offerDetails {
                    Text(offer)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .italic()
                }
            }
            .padding()
            .background(Color.purple.opacity(0.1))
            .cornerRadius(12)
        }
    }
    
    private var targetingSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Audience Targeting")
                .font(.headline)
            
            VStack(spacing: 8) {
                TargetingRow(label: "Age Range", value: campaign.targeting.ageRange.display)
                TargetingRow(label: "Gender", value: campaign.targeting.gender.rawValue)
                
                if !campaign.targeting.interests.isEmpty {
                    TargetingRow(label: "Interests", value: campaign.targeting.interests.prefix(3).joined(separator: ", "))
                }
                
                if let income = campaign.targeting.demographics.incomeLevel {
                    TargetingRow(label: "Income", value: income.rawValue)
                }
            }
            .padding()
            .background(Color(.systemGray6))
            .cornerRadius(12)
        }
    }
    
    private var budgetSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Budget & Bidding")
                .font(.headline)
            
            VStack(spacing: 8) {
                BudgetRow(label: "Daily Budget", value: "$\(String(format: "%.2f", campaign.budget.dailyBudget))")
                
                if let total = campaign.budget.totalBudget {
                    BudgetRow(label: "Total Budget", value: "$\(String(format: "%.2f", total))")
                }
                
                BudgetRow(label: "Bid Strategy", value: campaign.budget.bidStrategy.rawValue)
                
                if let cpc = campaign.budget.costPerClick {
                    BudgetRow(label: "Target CPC", value: "$\(String(format: "%.2f", cpc))")
                }
            }
            .padding()
            .background(Color(.systemGray6))
            .cornerRadius(12)
        }
    }
    
    private var scheduleSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Schedule")
                .font(.headline)
            
            VStack(spacing: 8) {
                ScheduleRow(label: "Start Date", value: campaign.schedule.startDate.formatted(date: .abbreviated, time: .omitted))
                
                if let end = campaign.schedule.endDate {
                    ScheduleRow(label: "End Date", value: end.formatted(date: .abbreviated, time: .omitted))
                }
                
                VStack(alignment: .leading, spacing: 4) {
                    Text("Active Days")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    
                    HStack(spacing: 4) {
                        ForEach(CampaignSchedule.DayOfWeek.allCases, id: \.self) { day in
                            Text(day.shortName)
                                .font(.caption2)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 4)
                                .background(campaign.schedule.activeDays.contains(day) ? Color.green : Color(.systemGray5))
                                .foregroundStyle(campaign.schedule.activeDays.contains(day) ? .white : .secondary)
                                .cornerRadius(4)
                        }
                    }
                }
                
                if let hours = campaign.schedule.activeHours {
                    ScheduleRow(label: "Active Hours", value: hours.display)
                }
            }
            .padding()
            .background(Color(.systemGray6))
            .cornerRadius(12)
        }
    }
    
    private var performanceSection: some View {
        let performance = vm.getPerformance(for: campaign.id)
        
        return VStack(alignment: .leading, spacing: 12) {
            Text("Performance")
                .font(.headline)
            
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                PerformanceCard(title: "Impressions", value: "\(performance.impressions)", icon: "eye.fill", color: .blue)
                PerformanceCard(title: "Clicks", value: "\(performance.clicks)", icon: "hand.tap.fill", color: .purple)
                PerformanceCard(title: "Conversions", value: "\(performance.conversions)", icon: "checkmark.circle.fill", color: .green)
                PerformanceCard(title: "Spend", value: "$\(String(format: "%.2f", performance.totalSpend))", icon: "dollarsign.circle.fill", color: .orange)
            }
            
            VStack(spacing: 8) {
                MetricRow(label: "CTR", value: String(format: "%.2f%%", performance.ctr))
                MetricRow(label: "Conversion Rate", value: String(format: "%.2f%%", performance.conversionRate))
                MetricRow(label: "Avg CPC", value: "$\(String(format: "%.2f", performance.averageCpc))")
                MetricRow(label: "Avg CPM", value: "$\(String(format: "%.2f", performance.averageCpm))")
            }
            .padding()
            .background(Color(.systemGray6))
            .cornerRadius(12)
        }
    }
}

// MARK: - Supporting Detail Views

struct TargetingRow: View {
    let label: String
    let value: String
    
    var body: some View {
        HStack {
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
            Spacer()
            Text(value)
                .font(.caption)
                .bold()
        }
    }
}

struct BudgetRow: View {
    let label: String
    let value: String
    
    var body: some View {
        HStack {
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
            Spacer()
            Text(value)
                .font(.caption)
                .bold()
        }
    }
}

struct ScheduleRow: View {
    let label: String
    let value: String
    
    var body: some View {
        HStack {
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
            Spacer()
            Text(value)
                .font(.caption)
                .bold()
        }
    }
}

struct MetricRow: View {
    let label: String
    let value: String
    
    var body: some View {
        HStack {
            Text(label)
                .font(.subheadline)
            Spacer()
            Text(value)
                .font(.subheadline)
                .bold()
        }
    }
}

struct PerformanceCard: View {
    let title: String
    let value: String
    let icon: String
    let color: Color
    
    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundStyle(color)
            
            Text(value)
                .font(.title3)
                .bold()
            
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(12)
    }
}

#Preview {
    CampaignsManagementView(vm: SocialMediaViewModel())
}
