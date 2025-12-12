//
//  WeatherManager.swift
//  simpli_weather
//
//  Created by Aidan Liu on 11/24/25.
//

import Foundation
import Combine
import WeatherKit
import CoreLocation

@MainActor
final class WeatherManager : ObservableObject {
    @Published var weather: Weather?
    @Published var errorMessage: String?
    private let service = WeatherService.shared
    
    func loadAustinWeather() async {
        await loadWeather(lat: 30.2672, lon: -97.7431)
    }
    
    func loadWeather(lat: Double, lon: Double) async {
        let location = CLLocation(latitude: lat, longitude: lon)
        do {
            let result = try await service.weather(for: location)
            self.weather = result
            self.errorMessage = nil
        } catch {
            self.errorMessage = error.localizedDescription
            print("Error fetching weather:", error)
        }
    }
}
