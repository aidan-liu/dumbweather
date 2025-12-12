//
//  LocationSearchView.swift
//  simpli_weather
//
//  Created by Aidan Liu on 11/27/25.
//

import SwiftUI
import MapKit
import CoreLocation

struct LocationSearchView: View {
    @Environment(\.dismiss) private var dismiss
    
    @State private var query: String = ""
    @State private var results: [MKMapItem] = []
    @FocusState private var isTextFieldFocused: Bool
    
    let onLocationSelected: (String, String, CLLocationCoordinate2D) -> Void
    
    var body: some View {
        NavigationStack {
            VStack {
                
                // MARK: - Search Bar
                ZStack(alignment: .leading) {
                    
                    // Magnifying Glass Icon INSIDE the textfield
                    Image(systemName: "magnifyingglass")
                        .foregroundColor(.white.opacity(0.45))
                        .font(.system(size: 20))
                        .padding(.leading, 20)
                        .zIndex(1)
                    // TextField
                    TextField("Search City", text: $query)
                        .autocorrectionDisabled(true)
                        .textInputAutocapitalization(.never)
                        .font(.custom("SFMono-Regular", size: 22))
                        .foregroundColor(.white)
                        .padding(.horizontal, 20)
                        .padding(.leading, 32)  // ← space for icon
                        .padding(.vertical, 14)
                        .focused($isTextFieldFocused)
                        .background(
                            RoundedRectangle(cornerRadius: 12)
                                .fill(Color(red: 0.078, green: 0.078, blue: 0.078))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(
                                    LinearGradient(
                                        colors: [
                                            Color.white.opacity(0.35),
                                            Color.white.opacity(0.08)
                                        ],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    ),
                                    lineWidth: 1
                                )
                        )
                        .onAppear {
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                                isTextFieldFocused = true
                            }
                        }
                        .onSubmit { Task { await performSearch() } }
                }
                .padding(.horizontal, 16)
                
                
                // MARK: - Results List
                List(results, id: \.self) { item in
                    Button {
                        select(item)
                    } label: {
                        VStack(alignment: .leading) {
                            Text(item.name ?? "Unknown")
                                .font(.custom("SFMono-Regular", size: 22))
                                .foregroundColor(.white)
                            
                            if let subtitle = item.placemark.title {
                                Text(subtitle)
                                    .font(.custom("SFMono-Regular", size: 15))
                                    .foregroundColor(.white.opacity(0.4))
                            }
                        }
                    }
                    .listRowBackground(Color(red: 0.10, green: 0.10, blue: 0.10))
                }
                .scrollContentBackground(.hidden)
            }
            .padding(.top, 10)
            .background(Color(red: 0.15, green: 0.15, blue: 0.15))
        }
        .background(Color(red: 0.03, green: 0.03, blue: 0.03))
    }
    
    // MARK: - Search Logic
    private func performSearch() async {
        guard !query.isEmpty else { return }
        
        let request = MKLocalSearch.Request()
        request.naturalLanguageQuery = query
        
        do {
            let response = try await MKLocalSearch(request: request).start()
            await MainActor.run {
                results = response.mapItems
            }
        } catch {
            print("Search error:", error)
        }
    }
    
    // MARK: - Selection Logic
    private func select(_ item: MKMapItem) {
        let placemark = item.placemark
        let newCity  = placemark.locality ?? item.name ?? "Unknown"
        let newState = placemark.administrativeArea ?? ""
        let coord    = placemark.coordinate
        
        onLocationSelected(newCity, newState, coord)
        dismiss()
    }
}
