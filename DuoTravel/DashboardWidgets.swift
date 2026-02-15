import SwiftUI
import PhotosUI

// MARK: - Weather Widget (Interactive)
struct WeatherWidget: View {
    let config: WidgetConfig
    let destination: String
    @State private var showWeather = false
    
    var body: some View {
        Button(action: { showWeather = true }) {
            SmallTile(icon: "cloud.sun.fill", title: "Weather", value: temperatureString)
        }
        .buttonStyle(TouchFeedback())
        .sheet(isPresented: $showWeather) {
            // Placeholder: wttr.in is a cool text-based weather service that looks good in Safari
            if let encodedDest = destination.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed),
               let url = URL(string: "https://wttr.in/\(encodedDest)") {
                SafariView(url: url)
                    .edgesIgnoringSafeArea(.all)
            } else {
                Text("Invalid Destination URL")
            }
        }
    }
    
    private var temperatureString: String {
        return config.temperatureUnit == "F" ? "62°F" : "17°C"
    }
}

// MARK: - Time Widget (Interactive)
struct TimeWidget: View {
    @Binding var config: WidgetConfig
    let onSave: (WidgetConfig) -> Void
    
    @State private var showSettings = false
    @State private var offset: Int = 0
    @State private var timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()
    @State private var timeString = ""
    
    var body: some View {
        Button(action: { 
            offset = config.timeOffset
            showSettings = true 
        }) {
            SmallTile(icon: "clock.fill", title: "Local Time", value: timeString)
        }
        .buttonStyle(TouchFeedback())
        .onReceive(timer) { _ in updateTime() }
        .onAppear { updateTime() }
        .sheet(isPresented: $showSettings) {
             NavigationView {
                 Form {
                     Section(header: Text("Time Difference")) {
                         Stepper("Offset: \(offset) hours", value: $offset, in: -24...24)
                         HStack {
                             Text("Current Config:")
                             Spacer()
                             Text("\(config.timeOffset) hrs")
                                 .foregroundColor(.gray)
                         }
                     }
                 }
                 .navigationTitle("Time Settings")
                 .navigationBarItems(
                    trailing: Button("Save") {
                        var newConfig = config
                        newConfig.timeOffset = offset
                        config = newConfig // Update binding
                        onSave(newConfig) // Persist
                        updateTime()
                        showSettings = false
                    }
                 )
             }
             .presentationDetents([.fraction(0.3)])
        }
    }
    
    private func updateTime() {
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        let targetDate = Date().addingTimeInterval(TimeInterval(config.timeOffset * 3600))
        timeString = formatter.string(from: targetDate)
    }
}

// MARK: - Currency Widget (Interactive)
struct CurrencyWidget: View {
    @Binding var config: WidgetConfig
    let onSave: (WidgetConfig) -> Void
    
    @State private var showSettings = false
    
    // Currencies list
    let currencies = ["EUR", "JPY", "GBP", "CAD", "AUD", "MXN", "CHF", "CNY"]
    
    var body: some View {
        Button(action: { showSettings = true }) {
            SmallTile(icon: "banknote.fill", title: displayTitle, value: displayValue)
        }
        .buttonStyle(TouchFeedback())
        .sheet(isPresented: $showSettings) {
            NavigationView {
                Form {
                    Section(header: Text("Target Currency")) {
                        Picker("Currency", selection: Binding(
                            get: { config.targetCurrency },
                            set: { newValue in
                                var newConfig = config
                                newConfig.targetCurrency = newValue
                                config = newConfig
                                onSave(newConfig)
                            }
                        )) {
                            ForEach(currencies, id: \.self) { code in
                                Text(code).tag(code)
                            }
                        }
                    }
                }
                .navigationTitle("Currency")
                .navigationBarItems(trailing: Button("Done") { showSettings = false })
            }
            .presentationDetents([.fraction(0.3)])
        }
    }
    
    private var displayTitle: String {
        return "1 USD ="
    }
    
    private var displayValue: String {
        return currencyDisplay(for: config.targetCurrency)
    }
    
    func currencyDisplay(for code: String) -> String {
        switch code {
        case "EUR": return "€0.92"
        case "JPY": return "¥149"
        case "GBP": return "£0.79"
        case "CAD": return "C$1.36"
        case "AUD": return "A$1.53"
        case "MXN": return "$17.05"
        case "CHF": return "Fr0.88"
        case "CNY": return "¥7.15"
        default: return "$?.??"
        }
    }
}

// MARK: - Packing Widget (Interactive)
struct PackingWidget: View {
    @Binding var config: WidgetConfig
    let tripId: UUID
    @ObservedObject var packingService: PackingService
    
    @State private var showPackingList = false
    
    var body: some View {
        Button(action: { showPackingList = true }) {
            SmallTile(icon: "suitcase.fill", title: "Packing", value: packingPercentage)
        }
        .buttonStyle(TouchFeedback())
        .sheet(isPresented: $showPackingList) {
            PackingListView(tripId: tripId, packingService: packingService)
        }
    }
    
    private var packingPercentage: String {
        let val = Int(packingService.getProgress() * 100)
        return "\(val)%"
    }
}

// MARK: - Tickets Widget (Interactive)
struct TicketsWidget: View {
    let trip: Trip
    @State private var showWallet = false
    
    var body: some View {
        Button(action: { showWallet = true }) {
            SmallTile(icon: "qrcode", title: "Tickets", value: "View")
        }
        .buttonStyle(TouchFeedback())
        .sheet(isPresented: $showWallet) {
            TicketWalletView(trip: trip)
        }
    }
}

// MARK: - PhotoWidget (Interactive)
// MARK: - PhotoWidget (Interactive)
struct PhotoWidget: View {
    @Binding var config: WidgetConfig
    let onSave: (WidgetConfig) -> Void
    
    @State private var selectedItem: PhotosPickerItem? = nil
    @State private var isLoading = false
    
    var body: some View {
        PhotosPicker(selection: $selectedItem, matching: .images) {
            ZStack {
                if let data = config.featuredPhotoData, let uiImage = UIImage(data: data) {
                    Image(uiImage: uiImage)
                        .resizable()
                        .scaledToFill()
                        .frame(height: 110)
                        .frame(maxWidth: .infinity) // Ensure it fills
                        .clipShape(RoundedRectangle(cornerRadius: 24))
                        .overlay(RoundedRectangle(cornerRadius: 24).stroke(Color.white.opacity(0.1), lineWidth: 1))
                } else {
                    GlassBox(height: 110) {
                        VStack {
                            if isLoading {
                                ProgressView()
                            } else {
                                Image(systemName: "photo")
                                    .font(.largeTitle).foregroundColor(.gray)
                                Text("Add Photo")
                                    .font(.caption).foregroundColor(.gray)
                            }
                        }
                        .frame(maxWidth: .infinity) // Hit test targets
                    }
                }
            }
            .contentShape(Rectangle()) // Ensure tap works
        }
        .buttonStyle(PlainButtonStyle()) // Avoid conflicts
        .onChange(of: selectedItem) { _, newItem in
            Task {
                isLoading = true
                if let data = try? await newItem?.loadTransferable(type: Data.self),
                   let uiImage = UIImage(data: data),
                   let compressedData = uiImage.jpegData(compressionQuality: 0.6) { // Compress!
                   
                    var newConfig = config
                    newConfig.featuredPhotoData = compressedData
                    config = newConfig
                    onSave(newConfig)
                }
                isLoading = false
            }
        }
    }
}
