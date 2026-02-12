//
//  LocationSearchView.swift
//  GeoFenceDemo
//
//  Created by Ramone Hayes on 2/12/26.
//

import SwiftUI
import MapKit
import Combine

// MARK: - Location Search View with Auto-Complete

struct LocationSearchView: View {
    @ObservedObject var vm: SocialMediaViewModel
    @Environment(\.dismiss) var dismiss
    
    @StateObject private var searchVM = LocationSearchViewModel()
    @State private var selectedLocation: SearchResult?
    @State private var showingCampaignCreator = false
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Search Bar
                searchBar
                
                // Search Results or Map
                if searchVM.isSearching {
                    searchResultsList
                } else if let location = selectedLocation {
                    selectedLocationView(location)
                } else {
                    welcomeView
                }
            }
            .navigationTitle("Find Location")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                
                if selectedLocation != nil {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("Create Campaign") {
                            showingCampaignCreator = true
                        }
                        .bold()
                    }
                }
            }
            .sheet(isPresented: $showingCampaignCreator) {
                if let location = selectedLocation {
                    QuickCampaignCreatorView(
                        vm: vm,
                        prefilledLocation: location
                    )
                }
            }
        }
    }
    
    // MARK: - Search Bar
    
    private var searchBar: some View {
        VStack(spacing: 8) {
            HStack(spacing: 12) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(.secondary)
                
                TextField("Search for business, address, or place...", text: $searchVM.searchQuery)
                    .textFieldStyle(.plain)
                    .autocorrectionDisabled()
                    .submitLabel(.search)
                
                if !searchVM.searchQuery.isEmpty {
                    Button {
                        searchVM.searchQuery = ""
                        selectedLocation = nil
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .padding()
            .background(Color(.systemGray6))
            .clipShape(RoundedRectangle(cornerRadius: 12))
            
            // Quick Search Chips
            if searchVM.searchQuery.isEmpty && selectedLocation == nil {
                quickSearchChips
            }
        }
        .padding()
    }
    
    private var quickSearchChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                QuickSearchChip(icon: "cup.and.saucer.fill", label: "Coffee Shops") {
                    searchVM.quickSearch("coffee shops near me")
                }
                QuickSearchChip(icon: "fork.knife", label: "Restaurants") {
                    searchVM.quickSearch("restaurants near me")
                }
                QuickSearchChip(icon: "cart.fill", label: "Retail Stores") {
                    searchVM.quickSearch("retail stores near me")
                }
                QuickSearchChip(icon: "building.2.fill", label: "Shopping Malls") {
                    searchVM.quickSearch("shopping malls near me")
                }
                QuickSearchChip(icon: "dumbbell.fill", label: "Gyms") {
                    searchVM.quickSearch("gyms near me")
                }
            }
        }
    }
    
    // MARK: - Search Results List
    
    private var searchResultsList: some View {
        List {
            ForEach(searchVM.searchResults) { result in
                SearchResultRow(result: result) {
                    selectedLocation = result
                    searchVM.searchQuery = result.name
                    searchVM.isSearching = false
                }
            }
        }
        .listStyle(.plain)
    }
    
    // MARK: - Selected Location View
    
    private func selectedLocationView(_ location: SearchResult) -> some View {
        VStack(spacing: 0) {
            // Map Preview
            Map(coordinateRegion: .constant(MKCoordinateRegion(
                center: location.coordinate,
                span: MKCoordinateSpan(latitudeDelta: 0.01, longitudeDelta: 0.01)
            )), annotationItems: [location]) { loc in
                MapAnnotation(coordinate: loc.coordinate) {
                    VStack {
                        Image(systemName: "mappin.circle.fill")
                            .font(.largeTitle)
                            .foregroundStyle(.red)
                        Text(loc.name)
                            .font(.caption)
                            .padding(4)
                            .background(.white)
                            .cornerRadius(4)
                    }
                }
            }
            .frame(height: 300)
            .allowsHitTesting(false)
            
            // Location Details
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    locationInfo(location)
                    radiusSelector
                    competitorInfo(location)
                    suggestedTargeting(location)
                }
                .padding()
            }
        }
    }
    
    private func locationInfo(_ location: SearchResult) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(location.name)
                .font(.title2)
                .bold()
            
            if let category = location.category {
                HStack {
                    Image(systemName: "tag.fill")
                    Text(category)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
            
            HStack {
                Image(systemName: "mappin.circle.fill")
                Text(location.address)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            
            if let phone = location.phoneNumber {
                HStack {
                    Image(systemName: "phone.fill")
                    Text(phone)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.systemGray6))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
    
    @State private var selectedRadius: Double = 500
    
    private var radiusSelector: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Geofence Radius")
                .font(.headline)
            
            HStack {
                Text("\(Int(selectedRadius))m")
                    .font(.title3)
                    .bold()
                    .foregroundStyle(.purple)
                    .frame(width: 80, alignment: .leading)
                
                Slider(value: $selectedRadius, in: 100...2000, step: 50)
            }
            
            Text(radiusDescription)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding()
        .background(Color(.systemGray6))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
    
    private var radiusDescription: String {
        switch selectedRadius {
        case 0..<200: return "Very tight radius - immediate vicinity only"
        case 200..<500: return "Good for quick-service businesses"
        case 500..<1000: return "Ideal for retail and restaurants"
        case 1000..<1500: return "Large area - shopping centers"
        default: return "Very large area - destination locations"
        }
    }
    
    private func competitorInfo(_ location: SearchResult) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Nearby Competitors")
                .font(.headline)
            
            if searchVM.nearbyCompetitors.isEmpty {
                Text("No competitors found nearby")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {
                ForEach(searchVM.nearbyCompetitors.prefix(3)) { competitor in
                    HStack {
                        Image(systemName: "building.2.fill")
                            .foregroundStyle(.orange)
                        
                        VStack(alignment: .leading, spacing: 2) {
                            Text(competitor.name)
                                .font(.subheadline)
                            Text("\(String(format: "%.0f", competitor.distance))m away")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                        
                        Spacer()
                        
                        Button {
                            // Add competitor geofence
                        } label: {
                            Image(systemName: "plus.circle.fill")
                                .foregroundStyle(.blue)
                        }
                    }
                    .padding(.vertical, 4)
                }
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
    
    private func suggestedTargeting(_ location: SearchResult) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Suggested Targeting")
                .font(.headline)
            
            let suggestions = searchVM.getSuggestedTargeting(for: location)
            
            VStack(alignment: .leading, spacing: 8) {
                TargetingSuggestion(
                    icon: "person.2.fill",
                    label: "Age Range",
                    value: suggestions.ageRange
                )
                
                TargetingSuggestion(
                    icon: "tag.fill",
                    label: "Interests",
                    value: suggestions.interests.joined(separator: ", ")
                )
                
                TargetingSuggestion(
                    icon: "clock.fill",
                    label: "Best Times",
                    value: suggestions.bestTimes
                )
                
                TargetingSuggestion(
                    icon: "dollarsign.circle.fill",
                    label: "Suggested Budget",
                    value: suggestions.suggestedBudget
                )
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
    
    // MARK: - Welcome View
    
    private var welcomeView: some View {
        VStack(spacing: 20) {
            Spacer()
            
            Image(systemName: "magnifyingglass.circle.fill")
                .font(.system(size: 80))
                .foregroundStyle(.purple.gradient)
            
            Text("Find Your Location")
                .font(.title2)
                .bold()
            
            Text("Search for your business, competitor locations, or high-traffic areas to start geofencing")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
            
            Spacer()
        }
        .padding()
    }
}

// MARK: - Supporting Views

struct QuickSearchChip: View {
    let icon: String
    let label: String
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.caption)
                Text(label)
                    .font(.caption)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(Color(.systemGray5))
            .foregroundStyle(.primary)
            .clipShape(Capsule())
        }
    }
}

struct SearchResultRow: View {
    let result: SearchResult
    let onSelect: () -> Void
    
    var body: some View {
        Button(action: onSelect) {
            HStack(spacing: 12) {
                Image(systemName: categoryIcon)
                    .font(.title3)
                    .foregroundStyle(.purple)
                    .frame(width: 40)
                
                VStack(alignment: .leading, spacing: 4) {
                    Text(result.name)
                        .font(.headline)
                        .foregroundStyle(.primary)
                    
                    Text(result.address)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                    
                    if let category = result.category {
                        Text(category)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
                
                Spacer()
                
                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding(.vertical, 8)
        }
    }
    
    private var categoryIcon: String {
        guard let category = result.category?.lowercased() else {
            return "mappin.circle.fill"
        }
        
        if category.contains("coffee") || category.contains("cafe") {
            return "cup.and.saucer.fill"
        } else if category.contains("restaurant") || category.contains("food") {
            return "fork.knife"
        } else if category.contains("retail") || category.contains("store") || category.contains("shop") {
            return "cart.fill"
        } else if category.contains("gym") || category.contains("fitness") {
            return "dumbbell.fill"
        } else if category.contains("hotel") {
            return "bed.double.fill"
        } else {
            return "building.2.fill"
        }
    }
}

struct TargetingSuggestion: View {
    let icon: String
    let label: String
    let value: String
    
    var body: some View {
        HStack {
            Image(systemName: icon)
                .foregroundStyle(.purple)
                .frame(width: 24)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(label)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(value)
                    .font(.subheadline)
            }
        }
    }
}

// MARK: - Search Result Model

struct SearchResult: Identifiable {
    let id = UUID()
    let name: String
    let address: String
    let coordinate: CLLocationCoordinate2D
    let category: String?
    let phoneNumber: String?
    let placeId: String?
    
    var geoLocation: GeoLocation {
        GeoLocation(
            latitude: coordinate.latitude,
            longitude: coordinate.longitude,
            address: address,
            city: nil,
            state: nil,
            zipCode: nil
        )
    }
}

struct CompetitorResult: Identifiable {
    let id = UUID()
    let name: String
    let distance: Double // in meters
    let coordinate: CLLocationCoordinate2D
}

struct TargetingSuggestions {
    let ageRange: String
    let interests: [String]
    let bestTimes: String
    let suggestedBudget: String
}

#Preview {
    LocationSearchView(vm: SocialMediaViewModel())
}
