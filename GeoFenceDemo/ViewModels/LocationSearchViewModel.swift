//
//  LocationSearchViewModel.swift
//  GeoFenceDemo
//
//  Created by Ramone Hayes on 2/12/26.
//

import Foundation
import MapKit
import Combine

// MARK: - Location Search ViewModel

@MainActor
class LocationSearchViewModel: NSObject, ObservableObject {
    @Published var searchQuery: String = ""
    @Published var searchResults: [SearchResult] = []
    @Published var isSearching: Bool = false
    @Published var nearbyCompetitors: [CompetitorResult] = []
    @Published var isLoading: Bool = false
    
    private var searchCompleter = MKLocalSearchCompleter()
    private var currentSearchTask: Task<Void, Never>?
    private var cancellables = Set<AnyCancellable>()
    
    override init() {
        super.init()
        searchCompleter.delegate = self
        searchCompleter.resultTypes = [.pointOfInterest, .address]
        setupSearchBinding()
    }
    
    // MARK: - Search Binding
    
    private func setupSearchBinding() {
        $searchQuery
            .debounce(for: .milliseconds(300), scheduler: RunLoop.main)
            .removeDuplicates()
            .sink { [weak self] query in
                guard let self else { return }
                
                if query.isEmpty {
                    self.searchResults = []
                    self.isSearching = false
                } else {
                    self.performSearch(query: query)
                }
            }
            .store(in: &cancellables)
    }
    
    // MARK: - Search Methods
    
    func performSearch(query: String) {
        isSearching = true
        isLoading = true
        searchCompleter.queryFragment = query
    }
    
    func quickSearch(_ query: String) {
        searchQuery = query
        performSearch(query: query)
    }
    
    func selectResult(_ result: MKLocalSearchCompletion) {
        let searchRequest = MKLocalSearch.Request(completion: result)
        let search = MKLocalSearch(request: searchRequest)
        
        isLoading = true
        
        search.start { [weak self] response, error in
            guard let self else { return }
            
            Task { @MainActor in
                self.isLoading = false
                
                if let error = error {
                    print("Search error: \(error.localizedDescription)")
                    return
                }
                
                guard let mapItem = response?.mapItems.first else { return }
                
                let searchResult = SearchResult(
                    name: mapItem.name ?? "Unknown",
                    address: self.formatAddress(mapItem.placemark),
                    coordinate: mapItem.placemark.coordinate,
                    category: mapItem.pointOfInterestCategory?.rawValue,
                    phoneNumber: mapItem.phoneNumber,
                    placeId: nil
                )
                
                // Find nearby competitors
                self.findNearbyCompetitors(around: searchResult.coordinate, category: searchResult.category)
            }
        }
    }
    
    private func formatAddress(_ placemark: MKPlacemark) -> String {
        var components: [String] = []
        
        if let street = placemark.thoroughfare {
            components.append(street)
        }
        if let city = placemark.locality {
            components.append(city)
        }
        if let state = placemark.administrativeArea {
            components.append(state)
        }
        if let zip = placemark.postalCode {
            components.append(zip)
        }
        
        return components.joined(separator: ", ")
    }
    
    // MARK: - Nearby Competitors
    
    func findNearbyCompetitors(around coordinate: CLLocationCoordinate2D, category: String?) {
        let request = MKLocalSearch.Request()
        request.naturalLanguageQuery = category ?? "businesses"
        request.region = MKCoordinateRegion(
            center: coordinate,
            latitudinalMeters: 1000,
            longitudinalMeters: 1000
        )
        
        let search = MKLocalSearch(request: request)
        search.start { [weak self] response, error in
            guard let self, let response = response else { return }
            
            let competitors = response.mapItems
                .filter { item in
                    // Exclude the original location
                    let distance = self.distance(
                        from: coordinate,
                        to: item.placemark.coordinate
                    )
                    return distance > 10 // More than 10 meters away
                }
                .map { item in
                    CompetitorResult(
                        name: item.name ?? "Unknown",
                        distance: self.distance(
                            from: coordinate,
                            to: item.placemark.coordinate
                        ),
                        coordinate: item.placemark.coordinate
                    )
                }
                .sorted { $0.distance < $1.distance }
            
            Task { @MainActor in
                self.nearbyCompetitors = Array(competitors.prefix(5))
            }
        }
    }
    
    private func distance(from: CLLocationCoordinate2D, to: CLLocationCoordinate2D) -> Double {
        let fromLocation = CLLocation(latitude: from.latitude, longitude: from.longitude)
        let toLocation = CLLocation(latitude: to.latitude, longitude: to.longitude)
        return fromLocation.distance(from: toLocation)
    }
    
    // MARK: - Targeting Suggestions
    
    func getSuggestedTargeting(for location: SearchResult) -> TargetingSuggestions {
        guard let category = location.category?.lowercased() else {
            return defaultSuggestions
        }
        
        // Coffee Shop / Cafe
        if category.contains("coffee") || category.contains("cafe") {
            return TargetingSuggestions(
                ageRange: "25-45",
                interests: ["Coffee", "Food & Dining", "Business", "Technology"],
                bestTimes: "6:00 AM - 10:00 AM, 2:00 PM - 4:00 PM",
                suggestedBudget: "$50-75/day"
            )
        }
        
        // Restaurant
        if category.contains("restaurant") || category.contains("food") {
            return TargetingSuggestions(
                ageRange: "21-55",
                interests: ["Food & Dining", "Restaurants", "Entertainment"],
                bestTimes: "11:00 AM - 2:00 PM, 5:00 PM - 8:00 PM",
                suggestedBudget: "$75-150/day"
            )
        }
        
        // Retail / Shopping
        if category.contains("retail") || category.contains("store") || category.contains("shop") {
            return TargetingSuggestions(
                ageRange: "18-45",
                interests: ["Shopping", "Fashion", "Retail", "Deals"],
                bestTimes: "10:00 AM - 8:00 PM",
                suggestedBudget: "$100-200/day"
            )
        }
        
        // Gym / Fitness
        if category.contains("gym") || category.contains("fitness") {
            return TargetingSuggestions(
                ageRange: "20-50",
                interests: ["Fitness", "Health & Wellness", "Sports"],
                bestTimes: "5:00 AM - 9:00 AM, 5:00 PM - 8:00 PM",
                suggestedBudget: "$40-80/day"
            )
        }
        
        // Bar / Nightlife
        if category.contains("bar") || category.contains("nightclub") {
            return TargetingSuggestions(
                ageRange: "21-40",
                interests: ["Nightlife", "Entertainment", "Music", "Events"],
                bestTimes: "5:00 PM - 12:00 AM",
                suggestedBudget: "$60-120/day"
            )
        }
        
        // Hotel
        if category.contains("hotel") || category.contains("lodging") {
            return TargetingSuggestions(
                ageRange: "25-65",
                interests: ["Travel", "Tourism", "Business Travel"],
                bestTimes: "All day",
                suggestedBudget: "$80-150/day"
            )
        }
        
        // Salon / Spa
        if category.contains("salon") || category.contains("spa") || category.contains("beauty") {
            return TargetingSuggestions(
                ageRange: "25-55",
                interests: ["Beauty", "Health & Wellness", "Self-care"],
                bestTimes: "9:00 AM - 6:00 PM",
                suggestedBudget: "$50-100/day"
            )
        }
        
        return defaultSuggestions
    }
    
    private var defaultSuggestions: TargetingSuggestions {
        TargetingSuggestions(
            ageRange: "25-55",
            interests: ["Local Business", "Shopping"],
            bestTimes: "9:00 AM - 6:00 PM",
            suggestedBudget: "$50-100/day"
        )
    }
}

// MARK: - MKLocalSearchCompleterDelegate

extension LocationSearchViewModel: MKLocalSearchCompleterDelegate {
    nonisolated func completerDidUpdateResults(_ completer: MKLocalSearchCompleter) {
        let results = completer.results.prefix(10).map { completion in
            // Create a simplified result for the list
            SearchResult(
                name: completion.title,
                address: completion.subtitle,
                coordinate: CLLocationCoordinate2D(latitude: 0, longitude: 0), // Will be filled when selected
                category: nil,
                phoneNumber: nil,
                placeId: nil
            )
        }
        
        Task { @MainActor in
            self.searchResults = Array(results)
            self.isLoading = false
        }
    }
    
    nonisolated func completer(_ completer: MKLocalSearchCompleter, didFailWithError error: Error) {
        print("Search completion error: \(error.localizedDescription)")
        Task { @MainActor in
            self.isLoading = false
        }
    }
}

// MARK: - Extended SearchResult for Completer

extension LocationSearchViewModel {
    func getFullLocationDetails(for completion: MKLocalSearchCompletion) async throws -> SearchResult {
        let searchRequest = MKLocalSearch.Request(completion: completion)
        let search = MKLocalSearch(request: searchRequest)
        
        return try await withCheckedThrowingContinuation { continuation in
            search.start { [weak self] response, error in
                guard let self else {
                    continuation.resume(throwing: NSError(domain: "LocationSearch", code: -1))
                    return
                }
                
                if let error = error {
                    continuation.resume(throwing: error)
                    return
                }
                
                guard let mapItem = response?.mapItems.first else {
                    continuation.resume(throwing: NSError(domain: "LocationSearch", code: -1))
                    return
                }
                
                let result = SearchResult(
                    name: mapItem.name ?? completion.title,
                    address: self.formatAddress(mapItem.placemark),
                    coordinate: mapItem.placemark.coordinate,
                    category: mapItem.pointOfInterestCategory?.rawValue,
                    phoneNumber: mapItem.phoneNumber,
                    placeId: nil
                )
                
                continuation.resume(returning: result)
            }
        }
    }
}
