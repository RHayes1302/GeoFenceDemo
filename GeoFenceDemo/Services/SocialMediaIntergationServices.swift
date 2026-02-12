//
//  SocialMediaIntergationServices.swift
//  GeoFenceDemo
//
//  Created by Ramone Hayes on 2/12/26.
//

import Foundation
import CoreLocation
import Combine

// MARK: - Social Media Integration Service

class SocialMediaService: NSObject, ObservableObject, CLLocationManagerDelegate {
    
    @Published var statusText: String = "Not started"
    @Published var lastTrigger: String = "No triggers yet"
    @Published var activeCampaigns: [SocialMediaCampaign] = []
    @Published var currentGeofenceTriggers: [GeofenceTrigger] = []
    @Published var isMonitoring: Bool = false
    
    private let manager = CLLocationManager()
    private var performanceData: [UUID: CampaignPerformance] = [:]
    
    // Callbacks
    var onGeofenceTrigger: ((SocialMediaCampaign, GeofenceTrigger.TriggerType) -> Void)?
    var onAdDelivered: ((SocialMediaCampaign, SocialPlatform) -> Void)?
    
    override init() {
        super.init()
        manager.delegate = self
        loadPerformanceData()
    }
    
    // MARK: - Permissions
    
    func requestPermissions() {
        manager.requestAlwaysAuthorization()
    }
    
    // MARK: - Campaign Management
    
    func startMonitoringCampaign(_ campaign: SocialMediaCampaign) {
        guard manager.authorizationStatus == .authorizedAlways else {
            statusText = "Always authorization required for geofencing"
            return
        }
        
        guard CLLocationManager.isMonitoringAvailable(for: CLCircularRegion.self) else {
            statusText = "Geofence not available on this device"
            return
        }
        
        guard manager.monitoredRegions.count < 20 else {
            statusText = "Maximum 20 geofences allowed"
            return
        }
        
        let center = CLLocationCoordinate2D(
            latitude: campaign.targetLocation.latitude,
            longitude: campaign.targetLocation.longitude
        )
        
        let region = CLCircularRegion(
            center: center,
            radius: campaign.radius,
            identifier: campaign.id.uuidString
        )
        
        region.notifyOnEntry = true
        region.notifyOnExit = true
        
        manager.startMonitoring(for: region)
        manager.requestState(for: region)
        
        activeCampaigns.append(campaign)
        isMonitoring = true
        statusText = "Monitoring \(activeCampaigns.count) campaign(s)"
    }
    
    func stopMonitoringCampaign(_ campaignId: UUID) {
        let idString = campaignId.uuidString
        
        for region in manager.monitoredRegions {
            if region.identifier == idString {
                manager.stopMonitoring(for: region)
                activeCampaigns.removeAll { $0.id == campaignId }
                
                if activeCampaigns.isEmpty {
                    isMonitoring = false
                    statusText = "Monitoring stopped"
                } else {
                    statusText = "Monitoring \(activeCampaigns.count) campaign(s)"
                }
                return
            }
        }
    }
    
    func stopAllCampaigns() {
        for region in manager.monitoredRegions {
            manager.stopMonitoring(for: region)
        }
        activeCampaigns.removeAll()
        isMonitoring = false
        statusText = "All campaigns stopped"
    }
    
    // MARK: - Ad Delivery Simulation
    
    func deliverAdsToSocialPlatforms(campaign: SocialMediaCampaign, trigger: GeofenceTrigger) {
        // In a real app, this would call actual social media platform APIs
        // For now, we'll simulate ad delivery
        
        for platform in campaign.platforms {
            // Simulate API call to platform
            deliverAdToPlatform(platform, campaign: campaign, trigger: trigger)
        }
    }
    
    private func deliverAdToPlatform(_ platform: SocialPlatform, campaign: SocialMediaCampaign, trigger: GeofenceTrigger) {
        // Simulate ad delivery to platform
        print("📱 Delivering ad to \(platform.rawValue)")
        print("   Campaign: \(campaign.name)")
        print("   Headline: \(campaign.adContent.headline)")
        print("   Budget: $\(campaign.budget.dailyBudget)/day")
        print("   Targeting: \(campaign.targeting.ageRange.display), \(campaign.targeting.gender.rawValue)")
        
        // Update performance metrics
        var performance = performanceData[campaign.id] ?? CampaignPerformance()
        performance.impressions += 1
        performance.reach += 1
        
        // Simulate random engagement
        if Bool.random() && Bool.random() { // ~25% click rate for demo
            performance.clicks += 1
            performance.engagement += 1
            
            if Bool.random() { // ~50% of clicks convert for demo
                performance.conversions += 1
            }
        }
        
        // Calculate spend based on bid strategy
        let cost: Double
        switch campaign.budget.bidStrategy {
        case .cpc:
            cost = campaign.budget.costPerClick ?? 0.50
        case .cpm:
            cost = (campaign.budget.costPerImpression ?? 2.0) / 1000
        default:
            cost = 0.30 // Default cost
        }
        
        performance.totalSpend += cost
        performance.lastUpdated = Date()
        
        performanceData[campaign.id] = performance
        savePerformanceData()
        
        // Notify callback
        onAdDelivered?(campaign, platform)
    }
    
    // MARK: - Helper Methods
    
    private func getCampaign(for regionId: String) -> SocialMediaCampaign? {
        guard let uuid = UUID(uuidString: regionId) else { return nil }
        return activeCampaigns.first { $0.id == uuid }
    }
    
    func getPerformance(for campaignId: UUID) -> CampaignPerformance {
        performanceData[campaignId] ?? CampaignPerformance()
    }
    
    // MARK: - CLLocationManagerDelegate
    
    func locationManager(_ manager: CLLocationManager, didStartMonitoringFor region: CLRegion) {
        if let campaign = getCampaign(for: region.identifier) {
            lastTrigger = "Started monitoring: \(campaign.businessName)"
        }
    }
    
    func locationManager(_ manager: CLLocationManager, didEnterRegion region: CLRegion) {
        guard let campaign = getCampaign(for: region.identifier) else { return }
        guard campaign.schedule.isActiveNow else {
            lastTrigger = "⏰ Outside campaign hours: \(campaign.businessName)"
            return
        }
        
        lastTrigger = "🎯 User entered: \(campaign.businessName) geofence"
        
        // Create trigger event
        let trigger = GeofenceTrigger(
            campaignId: campaign.id,
            campaignName: campaign.name,
            triggerType: .entered,
            location: campaign.targetLocation,
            platforms: campaign.platforms,
            adShown: true
        )
        
        currentGeofenceTriggers.insert(trigger, at: 0)
        
        // Deliver ads to configured platforms
        deliverAdsToSocialPlatforms(campaign: campaign, trigger: trigger)
        
        // Notify callback
        onGeofenceTrigger?(campaign, .entered)
    }
    
    func locationManager(_ manager: CLLocationManager, didExitRegion region: CLRegion) {
        guard let campaign = getCampaign(for: region.identifier) else { return }
        
        lastTrigger = "👋 User exited: \(campaign.businessName) geofence"
        
        let trigger = GeofenceTrigger(
            campaignId: campaign.id,
            campaignName: campaign.name,
            triggerType: .exited,
            location: campaign.targetLocation,
            platforms: campaign.platforms
        )
        
        currentGeofenceTriggers.insert(trigger, at: 0)
        onGeofenceTrigger?(campaign, .exited)
    }
    
    func locationManager(_ manager: CLLocationManager, didDetermineState state: CLRegionState, for region: CLRegion) {
        guard let campaign = getCampaign(for: region.identifier) else { return }
        
        switch state {
        case .inside:
            lastTrigger = "📍 User currently in: \(campaign.businessName) geofence"
        case .outside:
            lastTrigger = "📍 User outside: \(campaign.businessName) geofence"
        case .unknown:
            lastTrigger = "📍 Unknown state: \(campaign.businessName)"
        }
    }
    
    func locationManager(_ manager: CLLocationManager, monitoringDidFailFor region: CLRegion?, withError error: Error) {
        if let region = region, let campaign = getCampaign(for: region.identifier) {
            lastTrigger = "❌ Failed monitoring \(campaign.businessName): \(error.localizedDescription)"
        }
    }
    
    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        switch manager.authorizationStatus {
        case .notDetermined:
            statusText = "Permission: not determined"
        case .restricted:
            statusText = "Permission: restricted"
        case .denied:
            statusText = "Permission: denied - Enable in Settings"
        case .authorizedWhenInUse:
            statusText = "Permission: when in use (need 'always' for ads)"
        case .authorizedAlways:
            statusText = "Permission: always ✓"
        @unknown default:
            statusText = "Permission: unknown"
        }
    }
    
    // MARK: - Persistence
    
    private func savePerformanceData() {
        if let encoded = try? JSONEncoder().encode(performanceData) {
            UserDefaults.standard.set(encoded, forKey: "performanceData")
        }
    }
    
    private func loadPerformanceData() {
        guard let data = UserDefaults.standard.data(forKey: "performanceData"),
              let decoded = try? JSONDecoder().decode([UUID: CampaignPerformance].self, from: data) else {
            return
        }
        performanceData = decoded
    }
}

// MARK: - Mock Social Media API Integration

class SocialMediaAPIManager {
    static let shared = SocialMediaAPIManager()
    
    // In a real app, these would be actual API calls to social platforms
    
    func createFacebookAd(campaign: SocialMediaCampaign) async throws -> String {
        // Mock Facebook Ads API
        try await Task.sleep(nanoseconds: 500_000_000) // 0.5s
        return "fb_ad_\(UUID().uuidString)"
    }
    
    func createInstagramAd(campaign: SocialMediaCampaign) async throws -> String {
        // Mock Instagram Ads API
        try await Task.sleep(nanoseconds: 500_000_000)
        return "ig_ad_\(UUID().uuidString)"
    }
    
    func createTwitterAd(campaign: SocialMediaCampaign) async throws -> String {
        // Mock Twitter/X Ads API
        try await Task.sleep(nanoseconds: 500_000_000)
        return "x_ad_\(UUID().uuidString)"
    }
    
    func updateAdTargeting(adId: String, platform: SocialPlatform, location: GeoLocation, radius: Double) async throws {
        // Mock API call to update geotargeting
        try await Task.sleep(nanoseconds: 300_000_000)
        print("✅ Updated targeting for \(platform.rawValue): \(location.displayName), \(Int(radius))m radius")
    }
    
    func fetchAdPerformance(adId: String, platform: SocialPlatform) async throws -> CampaignPerformance {
        // Mock API call to fetch performance data
        try await Task.sleep(nanoseconds: 300_000_000)
        return CampaignPerformance()
    }
}
