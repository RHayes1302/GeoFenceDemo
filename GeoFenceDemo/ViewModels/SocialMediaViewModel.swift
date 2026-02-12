//
//  SocialMediaViewModel.swift
//  GeoFenceDemo
//
//  Created by Ramone Hayes on 2/12/26.
//

import Foundation
import CoreLocation
import Combine

class SocialMediaViewModel: ObservableObject {
    
    @Published var statusText: String = "Not started"
    @Published var lastTrigger: String = "No triggers yet"
    @Published var campaigns: [SocialMediaCampaign] = []
    @Published var triggers: [GeofenceTrigger] = []
    @Published var performanceMetrics: [UUID: CampaignPerformance] = [:]
    @Published var isMonitoring: Bool = false
    @Published var selectedPlatforms: Set<SocialPlatform> = []
    
    private let service: SocialMediaService
    private var cancellables = Set<AnyCancellable>()
    
    init(service: SocialMediaService = SocialMediaService()) {
        self.service = service
        loadData()
        bindService()
        loadSampleCampaigns()
    }
    
    // MARK: - Combine Bindings
    
    func bindService() {
        service.$statusText
            .receive(on: DispatchQueue.main)
            .assign(to: &$statusText)
        
        service.$lastTrigger
            .receive(on: DispatchQueue.main)
            .assign(to: &$lastTrigger)
        
        service.$isMonitoring
            .receive(on: DispatchQueue.main)
            .assign(to: &$isMonitoring)
        
        service.$currentGeofenceTriggers
            .receive(on: DispatchQueue.main)
            .sink { [weak self] newTriggers in
                guard let self else { return }
                self.triggers = newTriggers
                self.saveTriggers()
            }
            .store(in: &cancellables)
        
        // Handle geofence triggers
        service.onGeofenceTrigger = { [weak self] campaign, triggerType in
            self?.handleGeofenceTrigger(campaign: campaign, type: triggerType)
        }
        
        // Handle ad delivery
        service.onAdDelivered = { [weak self] campaign, platform in
            self?.updatePerformanceMetrics(for: campaign.id)
        }
    }
    
    // MARK: - Public Methods
    
    func requestPermissions() {
        service.requestPermissions()
    }
    
    func startMonitoringAllCampaigns() {
        campaigns.filter { $0.isActive && $0.schedule.isActiveNow }.forEach { campaign in
            service.startMonitoringCampaign(campaign)
        }
    }
    
    func stopMonitoringAllCampaigns() {
        service.stopAllCampaigns()
    }
    
    func addCampaign(_ campaign: SocialMediaCampaign) {
        campaigns.append(campaign)
        saveCampaigns()
        
        if campaign.isActive && campaign.schedule.isActiveNow {
            service.startMonitoringCampaign(campaign)
        }
    }
    
    func removeCampaign(_ campaign: SocialMediaCampaign) {
        service.stopMonitoringCampaign(campaign.id)
        campaigns.removeAll { $0.id == campaign.id }
        saveCampaigns()
    }
    
    func toggleCampaignStatus(_ campaignId: UUID) {
        guard let index = campaigns.firstIndex(where: { $0.id == campaignId }) else { return }
        var campaign = campaigns[index]
        
        // Create new campaign with toggled status
        let updatedCampaign = SocialMediaCampaign(
            id: campaign.id,
            name: campaign.name,
            businessName: campaign.businessName,
            targetLocation: campaign.targetLocation,
            radius: campaign.radius,
            platforms: campaign.platforms,
            adContent: campaign.adContent,
            targeting: campaign.targeting,
            budget: campaign.budget,
            schedule: campaign.schedule,
            isActive: !campaign.isActive,
            createdDate: campaign.createdDate
        )
        
        campaigns[index] = updatedCampaign
        
        if updatedCampaign.isActive {
            service.startMonitoringCampaign(updatedCampaign)
        } else {
            service.stopMonitoringCampaign(updatedCampaign.id)
        }
        
        saveCampaigns()
    }
    
    func clearTriggers() {
        triggers.removeAll()
        saveTriggers()
    }
    
    // MARK: - Analytics
    
    private func handleGeofenceTrigger(campaign: SocialMediaCampaign, type: GeofenceTrigger.TriggerType) {
        updatePerformanceMetrics(for: campaign.id)
    }
    
    private func updatePerformanceMetrics(for campaignId: UUID) {
        let performance = service.getPerformance(for: campaignId)
        performanceMetrics[campaignId] = performance
    }
    
    func getPerformance(for campaignId: UUID) -> CampaignPerformance {
        service.getPerformance(for: campaignId)
    }
    
    // MARK: - Computed Properties
    
    var activeCampaignCount: Int {
        campaigns.filter { $0.isActive }.count
    }
    
    var totalBudgetSpent: Double {
        performanceMetrics.values.reduce(0) { $0 + $1.totalSpend }
    }
    
    var totalImpressions: Int {
        performanceMetrics.values.reduce(0) { $0 + $1.impressions }
    }
    
    var totalClicks: Int {
        performanceMetrics.values.reduce(0) { $0 + $1.clicks }
    }
    
    var totalConversions: Int {
        performanceMetrics.values.reduce(0) { $0 + $1.conversions }
    }
    
    var averageCTR: Double {
        guard totalImpressions > 0 else { return 0 }
        return (Double(totalClicks) / Double(totalImpressions)) * 100
    }
    
    var averageConversionRate: Double {
        guard totalClicks > 0 else { return 0 }
        return (Double(totalConversions) / Double(totalClicks)) * 100
    }
    
    // MARK: - Sample Data
    
    private func loadSampleCampaigns() {
        guard campaigns.isEmpty else { return }
        
        campaigns = [
            // Coffee Shop Campaign
            SocialMediaCampaign(
                name: "Downtown Coffee Rush",
                businessName: "Brew & Bean Cafe",
                targetLocation: GeoLocation(
                    latitude: 32.715736,
                    longitude: -117.161087,
                    address: "555 Broadway",
                    city: "San Diego",
                    state: "CA",
                    zipCode: "92101"
                ),
                radius: 500,
                platforms: [.facebook, .instagram],
                adContent: AdCreative(
                    headline: "☕ 20% Off Your Morning Coffee!",
                    bodyText: "Start your day right with freshly brewed coffee. Visit us this morning and save 20%!",
                    callToAction: .getOffer,
                    imageUrl: nil,
                    videoUrl: nil,
                    offerDetails: "Valid for next 3 hours",
                    landingPageUrl: "https://brewandbean.com/offer"
                ),
                targeting: AudienceTargeting(
                    ageRange: AudienceTargeting.AgeRange(min: 25, max: 45),
                    gender: .all,
                    interests: ["Coffee", "Food & Dining", "Business"],
                    behaviors: ["Commuters", "Coffee Lovers"],
                    demographics: AudienceTargeting.Demographics(
                        incomeLevel: .medium,
                        educationLevel: .bachelors,
                        relationshipStatus: nil,
                        parentalStatus: nil
                    ),
                    customAudiences: ["Nearby Workers", "Morning Commuters"]
                ),
                budget: CampaignBudget(
                    dailyBudget: 50.00,
                    totalBudget: 500.00,
                    bidStrategy: .cpc,
                    costPerClick: 0.45,
                    costPerImpression: nil
                ),
                schedule: CampaignSchedule(
                    startDate: Date(),
                    endDate: Calendar.current.date(byAdding: .day, value: 30, to: Date()),
                    activeDays: [.monday, .tuesday, .wednesday, .thursday, .friday],
                    activeHours: CampaignSchedule.TimeRange(startHour: 7, endHour: 11)
                )
            ),
            
            // Restaurant Campaign
            SocialMediaCampaign(
                name: "Lunch Special Promotion",
                businessName: "The Lunch Spot",
                targetLocation: GeoLocation(
                    latitude: 32.708333,
                    longitude: -117.154722,
                    address: "789 Fifth Ave",
                    city: "San Diego",
                    state: "CA",
                    zipCode: "92101"
                ),
                radius: 750,
                platforms: [.facebook, .instagram, .tiktok],
                adContent: AdCreative(
                    headline: "🍽️ $10 Lunch Special Today!",
                    bodyText: "Delicious lunch for just $10. Choose from our signature dishes. Limited time!",
                    callToAction: .bookNow,
                    imageUrl: nil,
                    videoUrl: nil,
                    offerDetails: "Available 11 AM - 2 PM",
                    landingPageUrl: "https://thelunchspot.com/menu"
                ),
                targeting: AudienceTargeting(
                    ageRange: AudienceTargeting.AgeRange(min: 21, max: 55),
                    gender: .all,
                    interests: ["Food & Dining", "Restaurants", "Local Events"],
                    behaviors: ["Lunch Seekers", "Food Enthusiasts"],
                    demographics: AudienceTargeting.Demographics(
                        incomeLevel: .medium,
                        educationLevel: nil,
                        relationshipStatus: nil,
                        parentalStatus: nil
                    ),
                    customAudiences: ["Office Workers Nearby", "Repeat Customers"]
                ),
                budget: CampaignBudget(
                    dailyBudget: 75.00,
                    totalBudget: 1500.00,
                    bidStrategy: .cpm,
                    costPerClick: nil,
                    costPerImpression: 3.50
                ),
                schedule: CampaignSchedule(
                    startDate: Date(),
                    endDate: nil,
                    activeDays: Set(CampaignSchedule.DayOfWeek.allCases),
                    activeHours: CampaignSchedule.TimeRange(startHour: 10, endHour: 14)
                )
            ),
            
            // Retail Store Campaign
            SocialMediaCampaign(
                name: "Weekend Flash Sale",
                businessName: "Urban Fashion Outlet",
                targetLocation: GeoLocation(
                    latitude: 32.716572,
                    longitude: -117.162040,
                    address: "1234 India St",
                    city: "San Diego",
                    state: "CA",
                    zipCode: "92101"
                ),
                radius: 1000,
                platforms: [.instagram, .facebook, .snapchat],
                adContent: AdCreative(
                    headline: "🛍️ 50% OFF Everything This Weekend!",
                    bodyText: "Massive weekend sale! All apparel, accessories, and shoes. Don't miss out!",
                    callToAction: .shopNow,
                    imageUrl: nil,
                    videoUrl: nil,
                    offerDetails: "Saturday & Sunday only",
                    landingPageUrl: "https://urbanfashion.com/sale"
                ),
                targeting: AudienceTargeting(
                    ageRange: AudienceTargeting.AgeRange(min: 18, max: 35),
                    gender: .all,
                    interests: ["Fashion", "Shopping", "Style", "Trends"],
                    behaviors: ["Shoppers", "Fashion Forward"],
                    demographics: AudienceTargeting.Demographics(
                        incomeLevel: .medium,
                        educationLevel: nil,
                        relationshipStatus: nil,
                        parentalStatus: nil
                    ),
                    customAudiences: ["Past Customers", "Sale Shoppers", "Young Professionals"]
                ),
                budget: CampaignBudget(
                    dailyBudget: 100.00,
                    totalBudget: 800.00,
                    bidStrategy: .automatic,
                    costPerClick: nil,
                    costPerImpression: nil
                ),
                schedule: CampaignSchedule(
                    startDate: Date(),
                    endDate: Calendar.current.date(byAdding: .day, value: 7, to: Date()),
                    activeDays: [.saturday, .sunday],
                    activeHours: nil
                )
            )
        ]
        
        saveCampaigns()
    }
    
    // MARK: - Persistence
    
    private func saveCampaigns() {
        if let encoded = try? JSONEncoder().encode(campaigns) {
            UserDefaults.standard.set(encoded, forKey: "socialMediaCampaigns")
        }
    }
    
    private func saveTriggers() {
        if let encoded = try? JSONEncoder().encode(triggers) {
            UserDefaults.standard.set(encoded, forKey: "geofenceTriggers")
        }
    }
    
    private func loadData() {
        // Load campaigns
        if let data = UserDefaults.standard.data(forKey: "socialMediaCampaigns"),
           let decoded = try? JSONDecoder().decode([SocialMediaCampaign].self, from: data) {
            campaigns = decoded
        }
        
        // Load triggers
        if let data = UserDefaults.standard.data(forKey: "geofenceTriggers"),
           let decoded = try? JSONDecoder().decode([GeofenceTrigger].self, from: data) {
            triggers = decoded
        }
    }
}
