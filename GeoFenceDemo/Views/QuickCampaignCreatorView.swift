//
//  QuickCampaignCreatorView.swift
//  GeoFenceDemo
//
//  Created by Ramone Hayes on 2/12/26.
//

import SwiftUI
import CoreLocation

// MARK: - Quick Campaign Creator (Streamlined from Search)

struct QuickCampaignCreatorView: View {
    @ObservedObject var vm: SocialMediaViewModel
    let prefilledLocation: SearchResult
    @Environment(\.dismiss) var dismiss
    
    // Auto-filled from location
    @State private var businessName: String
    @State private var campaignName: String
    @State private var radius: Double = 500
    
    // Ad Content
    @State private var headline = ""
    @State private var bodyText = ""
    @State private var callToAction: AdCreative.CallToAction = .shopNow
    @State private var offerDetails = ""
    
    // Targeting (Pre-filled based on business type)
    @State private var minAge: Int
    @State private var maxAge: Int
    @State private var selectedGender: AudienceTargeting.Gender = .all
    @State private var interests: String
    
    // Budget (Pre-filled with suggestions)
    @State private var dailyBudget: String
    @State private var bidStrategy: CampaignBudget.BidStrategy = .cpc
    @State private var costPerClick: String = "0.50"
    
    // Platforms (Smart defaults)
    @State private var selectedPlatforms: Set<SocialPlatform>
    
    // Schedule (Smart defaults)
    @State private var selectedDays: Set<CampaignSchedule.DayOfWeek>
    @State private var useTimeRestriction = false
    @State private var startHour = 9
    @State private var endHour = 18
    
    init(vm: SocialMediaViewModel, prefilledLocation: SearchResult) {
        self.vm = vm
        self.prefilledLocation = prefilledLocation
        
        // Auto-fill business name from location
        _businessName = State(initialValue: prefilledLocation.name)
        _campaignName = State(initialValue: "\(prefilledLocation.name) - Location Campaign")
        
        // Get smart suggestions based on business type
        let searchVM = LocationSearchViewModel()
        let suggestions = searchVM.getSuggestedTargeting(for: prefilledLocation)
        
        // Parse age range
        let ageComponents = suggestions.ageRange.split(separator: "-")
        _minAge = State(initialValue: Int(ageComponents.first ?? "25") ?? 25)
        _maxAge = State(initialValue: Int(ageComponents.last ?? "45") ?? 45)
        
        // Set interests
        _interests = State(initialValue: suggestions.interests.joined(separator: ", "))
        
        // Parse budget suggestion (e.g., "$50-75/day" -> "62.50")
        let budgetStr = suggestions.suggestedBudget.replacingOccurrences(of: "$", with: "")
            .replacingOccurrences(of: "/day", with: "")
        let budgetComponents = budgetStr.split(separator: "-").compactMap({ Double($0) })
        if budgetComponents.count == 2 {
            _dailyBudget = State(initialValue: String(format: "%.0f", (budgetComponents[0] + budgetComponents[1]) / 2))
        } else {
            _dailyBudget = State(initialValue: "50")
        }
        
        // Smart platform selection based on business type
        _selectedPlatforms = State(initialValue: Self.getDefaultPlatforms(for: prefilledLocation))
        
        // Smart schedule based on business hours
        _selectedDays = State(initialValue: Self.getDefaultDays(for: prefilledLocation))
    }
    
    var body: some View {
        NavigationStack {
            Form {
                // Location Preview
                Section("Location") {
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(prefilledLocation.name)
                                .font(.headline)
                            Text(prefilledLocation.address)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        
                        Spacer()
                        
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundStyle(.green)
                    }
                    
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Radius: \(Int(radius))m")
                            .font(.caption)
                        Slider(value: $radius, in: 100...2000, step: 50)
                    }
                }
                
                // Campaign Basics
                Section("Campaign Details") {
                    TextField("Business Name", text: $businessName)
                    TextField("Campaign Name", text: $campaignName)
                }
                
                // Platforms (Quick Select)
                Section("Advertising Platforms") {
                    ForEach(SocialPlatform.allCases, id: \.self) { platform in
                        Toggle(isOn: Binding(
                            get: { selectedPlatforms.contains(platform) },
                            set: { isOn in
                                if isOn {
                                    selectedPlatforms.insert(platform)
                                } else {
                                    selectedPlatforms.remove(platform)
                                }
                            }
                        )) {
                            Label(platform.rawValue, systemImage: platform.icon)
                        }
                    }
                }
                
                // Ad Content
                Section("Your Advertisement") {
                    TextField("Headline (e.g., '20% OFF Today!')", text: $headline)
                    TextField("Description", text: $bodyText, axis: .vertical)
                        .lineLimit(2...4)
                    
                    Picker("Call to Action", selection: $callToAction) {
                        ForEach([AdCreative.CallToAction.shopNow, .learnMore, .bookNow, .getOffer, .callNow], id: \.self) { cta in
                            Text(cta.rawValue).tag(cta)
                        }
                    }
                    
                    TextField("Special Offer (optional)", text: $offerDetails)
                        .textInputAutocapitalization(.never)
                }
                
                // Targeting
                Section("Target Audience") {
                    Stepper("Min Age: \(minAge)", value: $minAge, in: 18...65)
                    Stepper("Max Age: \(maxAge)", value: $maxAge, in: 18...65)
                    
                    Picker("Gender", selection: $selectedGender) {
                        ForEach([AudienceTargeting.Gender.all, .male, .female], id: \.self) { gender in
                            Text(gender.rawValue).tag(gender)
                        }
                    }
                    
                    TextField("Interests", text: $interests)
                        .textInputAutocapitalization(.never)
                }
                
                // Budget
                Section("Budget & Bidding") {
                    HStack {
                        Text("Daily Budget")
                        Spacer()
                        Text("$")
                        TextField("50", text: $dailyBudget)
                            .keyboardType(.decimalPad)
                            .frame(width: 80)
                            .multilineTextAlignment(.trailing)
                    }
                    
                    Picker("Strategy", selection: $bidStrategy) {
                        Text("Cost Per Click").tag(CampaignBudget.BidStrategy.cpc)
                        Text("Cost Per 1000 Views").tag(CampaignBudget.BidStrategy.cpm)
                        Text("Automatic").tag(CampaignBudget.BidStrategy.automatic)
                    }
                    
                    if bidStrategy == .cpc {
                        HStack {
                            Text("Target CPC")
                            Spacer()
                            Text("$")
                            TextField("0.50", text: $costPerClick)
                                .keyboardType(.decimalPad)
                                .frame(width: 80)
                                .multilineTextAlignment(.trailing)
                        }
                    }
                }
                
                // Schedule
                Section("Campaign Schedule") {
                    Toggle("Time Restrictions", isOn: $useTimeRestriction)
                    
                    if useTimeRestriction {
                        Picker("Start Hour", selection: $startHour) {
                            ForEach(0..<24) { hour in
                                Text(String(format: "%02d:00", hour)).tag(hour)
                            }
                        }
                        
                        Picker("End Hour", selection: $endHour) {
                            ForEach(0..<24) { hour in
                                Text(String(format: "%02d:00", hour)).tag(hour)
                            }
                        }
                    }
                    
                    ForEach(CampaignSchedule.DayOfWeek.allCases, id: \.self) { day in
                        Toggle(isOn: Binding(
                            get: { selectedDays.contains(day) },
                            set: { isOn in
                                if isOn {
                                    selectedDays.insert(day)
                                } else {
                                    selectedDays.remove(day)
                                }
                            }
                        )) {
                            Text(day.rawValue.capitalized)
                        }
                    }
                }
            }
            .navigationTitle("Create Campaign")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Launch") {
                        createCampaign()
                    }
                    .bold()
                    .disabled(!isValid)
                }
            }
        }
    }
    
    private var isValid: Bool {
        !businessName.isEmpty &&
        !campaignName.isEmpty &&
        !headline.isEmpty &&
        !bodyText.isEmpty &&
        !selectedPlatforms.isEmpty &&
        !dailyBudget.isEmpty
    }
    
    private func createCampaign() {
        guard let budget = Double(dailyBudget) else { return }
        
        let adContent = AdCreative(
            headline: headline,
            bodyText: bodyText,
            callToAction: callToAction,
            imageUrl: nil,
            videoUrl: nil,
            offerDetails: offerDetails.isEmpty ? nil : offerDetails,
            landingPageUrl: nil
        )
        
        let interestArray = interests.split(separator: ",").map { String($0.trimmingCharacters(in: .whitespaces)) }
        
        let targeting = AudienceTargeting(
            ageRange: AudienceTargeting.AgeRange(min: minAge, max: maxAge),
            gender: selectedGender,
            interests: interestArray,
            behaviors: [],
            demographics: AudienceTargeting.Demographics(
                incomeLevel: nil,
                educationLevel: nil,
                relationshipStatus: nil,
                parentalStatus: nil
            ),
            customAudiences: []
        )
        
        let budgetConfig = CampaignBudget(
            dailyBudget: budget,
            totalBudget: nil,
            bidStrategy: bidStrategy,
            costPerClick: bidStrategy == .cpc ? Double(costPerClick) : nil,
            costPerImpression: nil
        )
        
        let schedule = CampaignSchedule(
            startDate: Date(),
            endDate: nil,
            activeDays: selectedDays,
            activeHours: useTimeRestriction ? CampaignSchedule.TimeRange(startHour: startHour, endHour: endHour) : nil
        )
        
        let campaign = SocialMediaCampaign(
            name: campaignName,
            businessName: businessName,
            targetLocation: prefilledLocation.geoLocation,
            radius: radius,
            platforms: Array(selectedPlatforms),
            adContent: adContent,
            targeting: targeting,
            budget: budgetConfig,
            schedule: schedule,
            isActive: true
        )
        
        vm.addCampaign(campaign)
        dismiss()
    }
    
    // MARK: - Smart Defaults
    
    static func getDefaultPlatforms(for location: SearchResult) -> Set<SocialPlatform> {
        guard let category = location.category?.lowercased() else {
            return [.facebook, .instagram]
        }
        
        if category.contains("coffee") || category.contains("cafe") {
            return [.facebook, .instagram]
        } else if category.contains("restaurant") {
            return [.facebook, .instagram, .tiktok]
        } else if category.contains("retail") || category.contains("fashion") {
            return [.instagram, .facebook, .snapchat]
        } else if category.contains("gym") || category.contains("fitness") {
            return [.instagram, .facebook]
        } else if category.contains("bar") || category.contains("nightclub") {
            return [.instagram, .snapchat]
        } else if category.contains("business") || category.contains("professional") {
            return [.linkedin, .facebook]
        }
        
        return [.facebook, .instagram]
    }
    
    static func getDefaultDays(for location: SearchResult) -> Set<CampaignSchedule.DayOfWeek> {
        guard let category = location.category?.lowercased() else {
            return Set(CampaignSchedule.DayOfWeek.allCases)
        }
        
        if category.contains("bar") || category.contains("nightclub") {
            return [.thursday, .friday, .saturday]
        } else if category.contains("restaurant") && category.contains("brunch") {
            return [.saturday, .sunday]
        }
        
        return Set(CampaignSchedule.DayOfWeek.allCases)
    }
}

#Preview {
    QuickCampaignCreatorView(
        vm: SocialMediaViewModel(),
        prefilledLocation: SearchResult(
            name: "Starbucks",
            address: "123 Main St, San Diego, CA",
            coordinate: CLLocationCoordinate2D(latitude: 32.7157, longitude: -117.1611),
            category: "cafe",
            phoneNumber: nil,
            placeId: nil
        )
    )
}
