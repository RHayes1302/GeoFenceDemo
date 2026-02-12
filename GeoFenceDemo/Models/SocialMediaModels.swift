//
//  SocialMediaViewModel.swift
//  GeoFenceDemo
//
//  Created by Ramone Hayes on 2/12/26.
//

import Foundation

// MARK: - Social Media Platform Integration

enum SocialPlatform: String, Codable, CaseIterable {
    case facebook = "Facebook"
    case instagram = "Instagram"
    case twitter = "Twitter/X"
    case tiktok = "TikTok"
    case linkedin = "LinkedIn"
    case snapchat = "Snapchat"
    
    var icon: String {
        switch self {
        case .facebook: return "f.circle.fill"
        case .instagram: return "camera.circle.fill"
        case .twitter: return "bird.circle.fill"
        case .tiktok: return "music.note.circle.fill"
        case .linkedin: return "briefcase.circle.fill"
        case .snapchat: return "video.circle.fill"
        }
    }
    
    var color: String {
        switch self {
        case .facebook: return "#1877F2"
        case .instagram: return "#E4405F"
        case .twitter: return "#1DA1F2"
        case .tiktok: return "#000000"
        case .linkedin: return "#0A66C2"
        case .snapchat: return "#FFFC00"
        }
    }
}

// MARK: - Geofence Campaign for Social Media Ads

struct SocialMediaCampaign: Identifiable, Codable {
    let id: UUID
    let name: String
    let businessName: String
    let targetLocation: GeoLocation
    let radius: Double
    let platforms: [SocialPlatform]
    let adContent: AdCreative
    let targeting: AudienceTargeting
    let budget: CampaignBudget
    let schedule: CampaignSchedule
    let isActive: Bool
    let createdDate: Date
    
    init(
        id: UUID = UUID(),
        name: String,
        businessName: String,
        targetLocation: GeoLocation,
        radius: Double = 1000,
        platforms: [SocialPlatform],
        adContent: AdCreative,
        targeting: AudienceTargeting,
        budget: CampaignBudget,
        schedule: CampaignSchedule = CampaignSchedule(),
        isActive: Bool = true,
        createdDate: Date = Date()
    ) {
        self.id = id
        self.name = name
        self.businessName = businessName
        self.targetLocation = targetLocation
        self.radius = radius
        self.platforms = platforms
        self.adContent = adContent
        self.targeting = targeting
        self.budget = budget
        self.schedule = schedule
        self.isActive = isActive
        self.createdDate = createdDate
    }
}

// MARK: - Location Model

struct GeoLocation: Codable, Equatable {
    let latitude: Double
    let longitude: Double
    let address: String
    let city: String?
    let state: String?
    let zipCode: String?
    
    var displayName: String {
        if let city = city, let state = state {
            return "\(city), \(state)"
        }
        return address
    }
    
    init(latitude: Double, longitude: Double, address: String, city: String? = nil, state: String? = nil, zipCode: String? = nil) {
        self.latitude = latitude
        self.longitude = longitude
        self.address = address
        self.city = city
        self.state = state
        self.zipCode = zipCode
    }
}

// MARK: - Ad Creative Content

struct AdCreative: Codable {
    let headline: String
    let bodyText: String
    let callToAction: CallToAction
    let imageUrl: String?
    let videoUrl: String?
    let offerDetails: String?
    let landingPageUrl: String?
    
    enum CallToAction: String, Codable {
        case shopNow = "Shop Now"
        case learnMore = "Learn More"
        case bookNow = "Book Now"
        case getOffer = "Get Offer"
        case callNow = "Call Now"
        case visitWebsite = "Visit Website"
        case signUp = "Sign Up"
        case download = "Download"
    }
}

// MARK: - Audience Targeting

struct AudienceTargeting: Codable {
    let ageRange: AgeRange
    let gender: Gender
    let interests: [String]
    let behaviors: [String]
    let demographics: Demographics
    let customAudiences: [String]
    
    enum Gender: String, Codable {
        case all = "All"
        case male = "Male"
        case female = "Female"
        case other = "Other"
    }
    
    struct AgeRange: Codable {
        let min: Int
        let max: Int
        
        var display: String {
            "\(min)-\(max)"
        }
    }
    
    struct Demographics: Codable {
        let incomeLevel: IncomeLevel?
        let educationLevel: EducationLevel?
        let relationshipStatus: [String]?
        let parentalStatus: [String]?
        
        enum IncomeLevel: String, Codable {
            case low = "Under $50k"
            case medium = "$50k-$100k"
            case high = "$100k-$150k"
            case veryHigh = "$150k+"
        }
        
        enum EducationLevel: String, Codable {
            case highSchool = "High School"
            case someCollege = "Some College"
            case bachelors = "Bachelor's Degree"
            case graduate = "Graduate Degree"
        }
    }
}

// MARK: - Campaign Budget

struct CampaignBudget: Codable {
    let dailyBudget: Double
    let totalBudget: Double?
    let bidStrategy: BidStrategy
    let costPerClick: Double?
    let costPerImpression: Double?
    
    enum BidStrategy: String, Codable {
        case automatic = "Automatic"
        case manual = "Manual Bid"
        case cpc = "Cost Per Click"
        case cpm = "Cost Per 1000 Impressions"
        case cpa = "Cost Per Acquisition"
    }
    
    var budgetDisplay: String {
        if let total = totalBudget {
            return "$\(String(format: "%.2f", dailyBudget))/day • $\(String(format: "%.2f", total)) total"
        }
        return "$\(String(format: "%.2f", dailyBudget))/day"
    }
}

// MARK: - Campaign Schedule

struct CampaignSchedule: Codable {
    let startDate: Date
    let endDate: Date?
    let activeDays: Set<DayOfWeek>
    let activeHours: TimeRange?
    
    enum DayOfWeek: String, Codable, CaseIterable {
        case monday, tuesday, wednesday, thursday, friday, saturday, sunday
        
        var shortName: String {
            String(rawValue.prefix(3)).capitalized
        }
    }
    
    struct TimeRange: Codable {
        let startHour: Int // 0-23
        let endHour: Int   // 0-23
        
        var display: String {
            let start = String(format: "%02d:00", startHour)
            let end = String(format: "%02d:00", endHour)
            return "\(start) - \(end)"
        }
    }
    
    init(
        startDate: Date = Date(),
        endDate: Date? = nil,
        activeDays: Set<DayOfWeek> = Set(DayOfWeek.allCases),
        activeHours: TimeRange? = nil
    ) {
        self.startDate = startDate
        self.endDate = endDate
        self.activeDays = activeDays
        self.activeHours = activeHours
    }
    
    var isActiveNow: Bool {
        let now = Date()
        
        // Check date range
        if now < startDate { return false }
        if let end = endDate, now > end { return false }
        
        // Check day of week
        let calendar = Calendar.current
        let weekday = calendar.component(.weekday, from: now)
        let dayNames: [DayOfWeek] = [.sunday, .monday, .tuesday, .wednesday, .thursday, .friday, .saturday]
        let currentDay = dayNames[weekday - 1]
        if !activeDays.contains(currentDay) { return false }
        
        // Check time of day
        if let hours = activeHours {
            let hour = calendar.component(.hour, from: now)
            if hour < hours.startHour || hour >= hours.endHour { return false }
        }
        
        return true
    }
}

// MARK: - Campaign Performance Analytics

struct CampaignPerformance: Codable {
    var impressions: Int = 0
    var clicks: Int = 0
    var conversions: Int = 0
    var totalSpend: Double = 0.0
    var reach: Int = 0
    var engagement: Int = 0
    var lastUpdated: Date = Date()
    
    // Calculated metrics
    var ctr: Double {
        guard impressions > 0 else { return 0 }
        return (Double(clicks) / Double(impressions)) * 100
    }
    
    var conversionRate: Double {
        guard clicks > 0 else { return 0 }
        return (Double(conversions) / Double(clicks)) * 100
    }
    
    var averageCpc: Double {
        guard clicks > 0 else { return 0 }
        return totalSpend / Double(clicks)
    }
    
    var averageCpm: Double {
        guard impressions > 0 else { return 0 }
        return (totalSpend / Double(impressions)) * 1000
    }
    
    var roas: Double { // Return on Ad Spend
        guard totalSpend > 0 else { return 0 }
        // Assuming $50 average order value
        let revenue = Double(conversions) * 50.0
        return (revenue / totalSpend) * 100
    }
}

// MARK: - Geofence Trigger Event

struct GeofenceTrigger: Identifiable, Codable {
    let id: UUID
    let campaignId: UUID
    let campaignName: String
    let userId: String // Anonymized user ID
    let triggerType: TriggerType
    let location: GeoLocation
    let timestamp: Date
    let platforms: [SocialPlatform]
    let adShown: Bool
    let userEngaged: Bool
    
    enum TriggerType: String, Codable {
        case entered = "Entered Geofence"
        case exited = "Exited Geofence"
        case dwellTime = "Dwell Time Met"
        case frequentVisitor = "Frequent Visitor"
    }
    
    init(
        id: UUID = UUID(),
        campaignId: UUID,
        campaignName: String,
        userId: String = UUID().uuidString,
        triggerType: TriggerType,
        location: GeoLocation,
        timestamp: Date = Date(),
        platforms: [SocialPlatform],
        adShown: Bool = false,
        userEngaged: Bool = false
    ) {
        self.id = id
        self.campaignId = campaignId
        self.campaignName = campaignName
        self.userId = userId
        self.triggerType = triggerType
        self.location = location
        self.timestamp = timestamp
        self.platforms = platforms
        self.adShown = adShown
        self.userEngaged = userEngaged
    }
}

// MARK: - Competitor Analysis

struct CompetitorLocation: Identifiable, Codable {
    let id: UUID
    let name: String
    let location: GeoLocation
    let category: String
    let isTracked: Bool
    
    init(id: UUID = UUID(), name: String, location: GeoLocation, category: String, isTracked: Bool = false) {
        self.id = id
        self.name = name
        self.location = location
        self.category = category
        self.isTracked = isTracked
    }
}

// MARK: - Attribution Model

struct Attribution: Codable {
    let campaignId: UUID
    let source: SocialPlatform
    let touchpoints: [Touchpoint]
    let conversionValue: Double
    let attributionModel: AttributionModel
    
    struct Touchpoint: Codable {
        let timestamp: Date
        let platform: SocialPlatform
        let interactionType: InteractionType
        let location: GeoLocation?
        
        enum InteractionType: String, Codable {
            case impression = "Ad Impression"
            case click = "Ad Click"
            case engagement = "Engagement"
            case conversion = "Conversion"
        }
    }
    
    enum AttributionModel: String, Codable {
        case firstTouch = "First Touch"
        case lastTouch = "Last Touch"
        case linear = "Linear"
        case timeDecay = "Time Decay"
        case positionBased = "Position Based"
    }
}
