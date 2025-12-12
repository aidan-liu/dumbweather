import SwiftUI
import WeatherKit
import CoreLocation

struct ContentView: View {
    @StateObject private var weatherManager = WeatherManager()
    
    // Defaults: Austin
    @AppStorage("city") private var city: String = "Austin"
    @AppStorage("state") private var state: String = "TX"
    @AppStorage("tempUnit") private var tempUnit: String = "C"          // "C" or "F"
    @AppStorage("latitude") private var latitude: Double = 30.2672
    @AppStorage("longitude") private var longitude: Double = -97.7431
    @AppStorage("measurementSystem") private var measurementSystem: String = "US" // "US" or "World"
    
    @State private var showingLocationSearch = false
    

    var body: some View {
        TabView {
            // MARK: - MAIN WEATHER TAB
            ZStack {
                Color.black.ignoresSafeArea()
                
                VStack(spacing: 16) {
                    
                    // city
                    Button {
                        showingLocationSearch = true
                    } label: {
                        Text((state.isEmpty || state == city) ? city : "\(city), \(state)")
                            .font(.custom("SFMono-Regular", size: 22))
                    }
                    
                    Spacer()
                    
                    // weather
                    if let weather = weatherManager.weather {
                        let tempMeasurement = weather.currentWeather.temperature
                        let displayTemp: Double = {
                            if tempUnit == "F" {
                                return tempMeasurement.converted(to: .fahrenheit).value
                            } else {
                                return tempMeasurement.converted(to: .celsius).value
                            }
                        }()
                        
                        Text(String(format: "%.1f°", displayTemp))
                            .font(.custom("SFMono-Bold", size: 90))

                        Spacer()
                        
                        if let today = weather.dailyForecast.first {
                            VStack(alignment: .leading) {
                                // high & low
                                VStack(alignment: .leading, spacing: 5) {
                                    Text("High \(formatTempInt(today.highTemperature))")
                                    Text("Low  \(formatTempInt(today.lowTemperature))")
                                }
                                
                                Spacer().frame(height: 35)
                                
                                // text description
                                VStack(alignment: .leading, spacing: 5) {
                                    Text("Today's weather is")
                                    
                                    // Use Celsius internally for the comfort text
                                    let tempC = weather.currentWeather.temperature
                                        .converted(to: .celsius).value
                                    
                                    let (label, color) = getWeatherText(
                                        temp: Int(tempC)
                                    )
                                    
                                    Text(label)
                                        .foregroundColor(color)
                                    
                                    Text("and " + weather.currentWeather.condition.description.lowercased())
                                }
                            }
                            .font(.custom("SFMono-Regular", size: 22))
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    } else {
                        Text("Loading...")
                    }
                    
                }
                .padding()
                .task {
                    // Always load using the *stored* coordinates
                    await weatherManager.loadWeather(lat: latitude, lon: longitude)
                }
                .kerning(1)
                .foregroundColor(.white)
                .sheet(isPresented: $showingLocationSearch) {
                    LocationSearchView { newCity, newState, coordinate in
                        city = newCity
                        state = newState
                        latitude = coordinate.latitude
                        longitude = coordinate.longitude
                        
                        Task {
                            await weatherManager.loadWeather(
                                lat: coordinate.latitude,
                                lon: coordinate.longitude
                            )
                        }
                    }
                }
            }
            .tag(0)
            
            
            // MARK: - EXTRA INFO TAB
            ZStack {
                Color.black.ignoresSafeArea()
                
                if let weather = weatherManager.weather,
                   let today = weather.dailyForecast.first {
                    
                    let current = weather.currentWeather
                    
                    ScrollView {
                        VStack(alignment: .leading, spacing: 24) {
                            
                            // Title
                            Text("Extra Information")
                                .font(.custom("SFMono-Bold", size: 26))
                                .padding(.bottom, 4)
                            
                            Divider()
                                .background(Color.white.opacity(0.4))
                            
                            
                            // MARK: - Apparent Temperature Section
                            VStack(alignment: .leading, spacing: 8) {
                                HStack(spacing: 8) {
                                    Image(systemName: "thermometer")
                                    Text("Apparent temperature")
                                }
                                .font(.custom("SFMono-Regular", size: 20))
                                
                                
                                HStack(spacing: 0) {
                                    // Feeling
                                    HStack {
                                        Text(formatTempInt(current.apparentTemperature))
                                            .font(.custom("SFMono-Bold", size: 40))
                                    }
                                    .frame(maxWidth: .infinity, minHeight: 44)
                                }
                                .font(.custom("SFMono-Regular", size: 16))
                                .padding(.top, 10)
                            }
                            
                            
                            Divider()
                                .background(Color.white.opacity(0.4))
                            
                            
                            // MARK: - Live Weather Stats
                            VStack(alignment: .leading, spacing: 12) {
                                HStack(spacing: 8) {
                                    Image(systemName: "gauge.medium")
                                    Text("Current conditions")
                                }
                                .font(.custom("SFMono-Regular", size: 20))
                                
                                VStack(spacing: 10) {
                                    infoRow(icon: "humidity",
                                            label: "Humidity",
                                            value: "\(Int(current.humidity * 100))%")
                                    
                                    infoRow(icon: "wind",
                                            label: "Wind",
                                            value: formatWind(current.wind.speed))
                                    
                                    // wind quality
                                    infoRow(icon: "wind.circle",
                                            label: "Wind quality",
                                            value: windQualityDescription(speed: current.wind.speed))
                                    
                                    // gusts if available
                                    if let gust = current.wind.gust {
                                        infoRow(icon: "tornado",
                                                label: "Wind gusts",
                                                value: formatWind(gust))
                                    }
                                    
                                    infoRow(icon: "sun.max",
                                            label: "UV Index",
                                            value: "\(current.uvIndex.value) · \(current.uvIndex.category.description)")
                                    
                                    infoRow(icon: "eye",
                                            label: "Visibility",
                                            value: formatVisibility(current.visibility))
                                    
                                    infoRow(icon: "barometer",
                                            label: "Pressure",
                                            value: formatPressure(current.pressure))
                                    
                                    // cloud cover
                                    infoRow(icon: "cloud",
                                            label: "Cloud cover",
                                            value: "\(Int(current.cloudCover * 100))%")
                                }
                            }
                            
                            
                            Divider()
                                .background(Color.white.opacity(0.4))
                            
                            
                            // MARK: - Sun & Moon
                            VStack(alignment: .leading, spacing: 12) {
                                HStack(spacing: 8) {
                                    Image(systemName: "sun.max")
                                    Text("Sun & Moon")
                                }
                                .font(.custom("SFMono-Regular", size: 20))
                                
                                VStack(spacing: 10) {
                                    infoRow(icon: "sunrise",
                                            label: "Sunrise",
                                            value: today.sun.sunrise?.formatted(date: .omitted, time: .shortened) ?? "--")
                                    
                                    infoRow(icon: "sunset",
                                            label: "Sunset",
                                            value: today.sun.sunset?.formatted(date: .omitted, time: .shortened) ?? "--")
                                    
                                    // Moon times
                                    infoRow(icon: "moon.stars",
                                            label: "Moonrise",
                                            value: today.moon.moonrise?.formatted(date: .omitted, time: .shortened) ?? "--")
                                    
                                    infoRow(icon: "moon",
                                            label: "Moonset",
                                            value: today.moon.moonset?.formatted(date: .omitted, time: .shortened) ?? "--")
                                    
                                    // Moon phase
                                    infoRow(icon: "moon.stars.fill",
                                            label: "Moon phase",
                                            value: moonPhaseText(today.moon.phase))
                                }
                            }
                        }
                        .padding(.horizontal, 20)
                        .padding(.top, 24)
                        .foregroundColor(.white)
                        .font(.custom("SFMono-Regular", size: 18))
                    }
                    
                } else {
                    Text("Loading...")
                        .foregroundColor(.white)
                }
            }
            .tag(1)
            
            
            // MARK: - SETTINGS TAB
            ZStack {
                Color.black.ignoresSafeArea()
                
                ScrollView {
                    VStack(alignment: .leading, spacing: 24) {
                        
                        // Title
                        Text("Settings")
                            .font(.custom("SFMono-Bold", size: 26))
                            .padding(.bottom, 4)
                        
                        Divider()
                            .background(Color.white.opacity(0.4))
                        
                        
                        // Temperature unit
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Temperature unit")
                                .font(.custom("SFMono-Regular", size: 18))
                            
                            Picker("", selection: $tempUnit) {
                                Text("Celsius (°C)").tag("C")
                                Text("Fahrenheit (°F)").tag("F")
                            }
                            
                            .pickerStyle(.segmented)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding()
                        .background(Color.white.opacity(0.06))
                        .cornerRadius(12)
                        
                        
                        // Measurement system
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Measurement system")
                                .font(.custom("SFMono-Regular", size: 18))
                            
                            Picker("", selection: $measurementSystem) {
                                Text("US").tag("US")
                                Text("World").tag("World")
                            }
                            .pickerStyle(.segmented)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding()
                        .background(Color.white.opacity(0.06))
                        .cornerRadius(12)
                        
                        
                        Divider()
                            .background(Color.white.opacity(0.4))
                        
                        Spacer()
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 24)
                    .foregroundColor(.white)
                    .font(.custom("SFMono-Regular", size: 18))
                }
            }
            .tag(2)
        }
        .tabViewStyle(PageTabViewStyle(indexDisplayMode: .always))
        .ignoresSafeArea()
    }
    
    func moonPhaseText(_ phase: MoonPhase) -> String {
        switch phase {
        case .new:
            return "New moon"
        case .waxingCrescent:
            return "Waxing crescent"
        case .firstQuarter:
            return "First quarter"
        case .waxingGibbous:
            return "Waxing gibbous"
        case .full:
            return "Full moon"
        case .waningGibbous:
            return "Waning gibbous"
        case .lastQuarter:
            return "Last quarter"
        case .waningCrescent:
            return "Waning crescent"
        @unknown default:
            return "Moon"
        }
    }
    
    // Simple icon + label + value row
    private func infoRow(icon: String, label: String, value: String) -> some View {
        HStack {
            Image(systemName: icon)
                .frame(width: 22)
            Text(label)
            Spacer()
            Text(value)
                .foregroundColor(.white.opacity(0.8))
        }
        .font(.custom("SFMono-Regular", size: 16))
    }
    
    // Format a temp as an integer with °, respecting the selected unit
    private func formatTempInt(_ temp: Measurement<UnitTemperature>) -> String {
        let value: Double
        if tempUnit == "F" {
            value = temp.converted(to: .fahrenheit).value
        } else {
            value = temp.converted(to: .celsius).value
        }
        return "\(Int(round(value)))°"
    }
    
    // Wind speed formatter (US vs World)
    private func formatWind(_ speed: Measurement<UnitSpeed>) -> String {
        if measurementSystem == "US" {
            let mph = speed.converted(to: .milesPerHour).value
            return "\(Int(round(mph))) mph"
        } else {
            let kph = speed.converted(to: .kilometersPerHour).value
            return "\(Int(round(kph))) km/h"
        }
    }
    
    // Visibility formatter
    private func formatVisibility(_ vis: Measurement<UnitLength>) -> String {
        if measurementSystem == "US" {
            let miles = vis.converted(to: .miles).value
            return String(format: "%.1f mi", miles)
        } else {
            let km = vis.converted(to: .kilometers).value
            return String(format: "%.1f km", km)
        }
    }
    
    // Pressure formatter
    private func formatPressure(_ p: Measurement<UnitPressure>) -> String {
        if measurementSystem == "US" {
            let inHg = p.converted(to: .inchesOfMercury).value
            return String(format: "%.2f inHg", inHg)
        } else {
            let hPa = p.converted(to: .hectopascals).value
            return String(format: "%.0f hPa", hPa)
        }
    }
    
    func windQualityDescription(speed: Measurement<UnitSpeed>) -> String {
        let kph = speed.converted(to: .kilometersPerHour).value
        
        switch kph {
        case 0..<5:
            return "Calm"
        case 5..<15:
            return "Light breeze"
        case 15..<30:
            return "Breezy"
        case 30..<50:
            return "Windy"
        case 50..<70:
            return "Very windy"
        default:
            return "Strong / severe"
        }
    }
    
    func getWeatherText(temp: Int) -> (String, Color) {
        switch temp {
        case Int.min ..< -9:
            return ("Frigid", Color(red: 0.6, green: 0.8, blue: 1.0))
        case -9 ... 0:
            return ("Cold", Color(red: 0.5, green: 0.7, blue: 1.0))
        case 1 ... 4:
            return ("Chilly", Color(red: 0.4, green: 0.6, blue: 1.0))
        case 5 ... 8:
            return ("Brisk", Color(red: 0.35, green: 0.55, blue: 1.0))
        case 9 ... 13:
            return ("Cool", Color(red: 0.3, green: 0.5, blue: 1.0))
        case 14 ... 18:
            return ("Coolish", Color(red: 0.25, green: 0.45, blue: 1.0))
        case 19 ... 25:
            return ("Perfect", Color(red: 1.0, green: 0.84, blue: 0.2))
        case 26 ... 29:
            return ("Warm", Color(red: 1.0, green: 0.6, blue: 0.3))
        case 30 ... 33:
            return ("Hot", Color(red: 1.0, green: 0.3, blue: 0.2))
        case 34 ... Int.max:
            return ("Scorching", Color(red: 1.0, green: 0.15, blue: 0.1))
        default:
            return ("Unknown", Color.gray)
        }
    }
}

#Preview {
    ContentView()
}
