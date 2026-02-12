//
//  CreateCampaignView.swift
//  GeoFenceDemo
//
//  Created by Ramone Hayes on 2/12/26.
//

import SwiftUI

struct CreateCampaignView: View {
    @ObservedObject var vm: SocialMediaViewModel
    @Environment(\.dismiss) var dismiss
    
    // Campaign Details
    @State private var businessName = ""
    @State private var campaignName = ""
    @State private var address = ""
    @State private var latitude = ""
    @State private var longitude = ""
    @State private var radius: Double = 500
    
    // Ad Content
    @State private var headline = ""
    @State private var bodyText = ""
    @State private var callToAction: AdCreative.CallToAction = .shopNow
    @State private var offerDetails = ""
    
    // Targeting
    @State private var minAge: Int = 18
    @State private var maxAge: Int = 65
    @State private var selectedGender: AudienceTargeting.Gender = .all
    @State private var interests: String = ""
    
    // Budget
    @State private var dailyBudget: String = "50"
    @State private var bidStrategy: CampaignBudget.BidStrategy = .cpc
    @State private var costPerClick: String = "0.50"
    
    // Platforms
    @State private var selectedPlatforms: Set<SocialPlatform> = [.facebook, .instagram]
    
    // Schedule
    @State private var selectedDays: Set<CampaignSchedule.DayOfWeek> = Set(CampaignSchedule.DayOfWeek.allCases)
    
    var body: some View {
        NavigationStack {
            Form {
                // Business Info
                Section("Business Information") {
                    TextField("Business Name", text: $businessName)
                    TextField("Campaign Name", text: $campaignName)
                }
                
                // Location
                Section("Location") {
                    TextField("Address", text: $address)
                    TextField("Latitude", text: $latitude)
                        .keyboardType(.decimalPad)
                    TextField("Longitude", text: $longitude)
                        .keyboardType(.decimalPad)
                    
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Radius: \(Int(radius))m")
                            .font(.caption)
                        Slider(value: $radius, in: 100...2000, step: 50)
                    }
                }
                
                // Platforms
                Section("Social Media Platforms") {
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
                Section("Ad Creative") {
                    TextField("Headline", text: $headline)
                    TextField("Body Text", text: $bodyText, axis: .vertical)
                        .lineLimit(3...6)
                    
                    Picker("Call to Action", selection: $callToAction) {
                        ForEach([AdCreative.CallToAction.shopNow, .learnMore, .bookNow, .getOffer, .callNow], id: \.self) { cta in
                            Text(cta.rawValue).tag(cta)
                        }
                    }
                    
                    TextField("Offer Details (optional)", text: $offerDetails)
                }
                
                // Targeting
                Section("Audience Targeting") {
                    Stepper("Min Age: \(minAge)", value: $minAge, in: 18...65)
                    Stepper("Max Age: \(maxAge)", value: $maxAge, in: 18...65)
                    
                    Picker("Gender", selection: $selectedGender) {
                        ForEach([AudienceTargeting.Gender.all, .male, .female], id: \.self) { gender in
                            Text(gender.rawValue).tag(gender)
                        }
                    }
                    
                    TextField("Interests (comma separated)", text: $interests)
                }
                
                // Budget
                Section("Budget") {
                    TextField("Daily Budget ($)", text: $dailyBudget)
                        .keyboardType(.decimalPad)
                    
                    Picker("Bid Strategy", selection: $bidStrategy) {
                        Text("Cost Per Click").tag(CampaignBudget.BidStrategy.cpc)
                        Text("Cost Per 1000 Impressions").tag(CampaignBudget.BidStrategy.cpm)
                        Text("Automatic").tag(CampaignBudget.BidStrategy.automatic)
                    }
                    
                    if bidStrategy == .cpc {
                        TextField("Cost Per Click ($)", text: $costPerClick)
                            .keyboardType(.decimalPad)
                    }
                }
                
                // Schedule
                Section("Active Days") {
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
            .navigationTitle("New Campaign")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Create") {
                        createCampaign()
                    }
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
        !latitude.isEmpty &&
        !longitude.isEmpty
    }
    
    private func createCampaign() {
        guard let lat = Double(latitude),
              let lng = Double(longitude),
              let budget = Double(dailyBudget) else {
            return
        }
        
        let location = GeoLocation(
            latitude: lat,
            longitude: lng,
            address: address,
            city: nil,
            state: nil,
            zipCode: nil
        )
        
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
            activeHours: nil
        )
        
        let campaign = SocialMediaCampaign(
            name: campaignName,
            businessName: businessName,
            targetLocation: location,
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
}

#Preview {
    CreateCampaignView(vm: SocialMediaViewModel())
}
