import SwiftUI

struct PlanTripView: View {
    @Environment(\.dismiss) var dismiss
    @ObservedObject var store: TripStore
    
    // Form Inputs
    @State private var destination: String = ""
    @State private var budget: String = ""
    @State private var coverImage: String = "airplane"
    
    // Smart Date Logic
    @State private var startDate: Date = Date()
    @State private var endDate: Date = Date().addingTimeInterval(86400 * 7)
    
    // Relay Race State
    @State private var showCalendar: Bool = false
    @State private var editingDateType: String = "start"
    
    @FocusState private var isDestinationFocused: Bool
    @FocusState private var isBudgetFocused: Bool
    
    let icons = ["airplane", "car.fill", "tram.fill", "figure.walk", "ferry.fill"]
    
    var dateFormatter: DateFormatter {
        let f = DateFormatter()
        f.dateStyle = .medium
        return f
    }
    
    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Where")) {
                    TextField("Destination (e.g. Italy)", text: $destination)
                        .focused($isDestinationFocused)
                        .focusableBox(isFocused: $isDestinationFocused)
                }
                
                Section(header: Text("When")) {
                    Button(action: {
                        editingDateType = "start"
                        showCalendar = true
                    }) {
                        HStack {
                            Text("Start Date")
                                .foregroundColor(.primary)
                            Spacer()
                            Text(dateFormatter.string(from: startDate))
                                .foregroundColor(.blue)
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(TouchFeedback())
                    
                    Button(action: {
                        editingDateType = "end"
                        showCalendar = true
                    }) {
                        HStack {
                            Text("End Date")
                                .foregroundColor(.primary)
                            Spacer()
                            Text(dateFormatter.string(from: endDate))
                                .foregroundColor(.blue)
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(TouchFeedback())
                }
                
                Section(header: Text("The Numbers")) {
                    HStack {
                        Text("$")
                        TextField("Total Budget", text: $budget)
                            .focused($isBudgetFocused)
                            .keyboardType(.decimalPad)
                            .focusableBox(isFocused: $isBudgetFocused)
                    }
                }
                
                Section(header: Text("Trip Icon")) {
                    HStack(spacing: 15) {
                        ForEach(icons, id: \.self) { icon in
                            Button(action: { coverImage = icon }) {
                                Image(systemName: icon)
                                    .font(.title2)
                                    .foregroundColor(coverImage == icon ? .blue : .gray)
                                    .padding(10)
                                    .background(coverImage == icon ? Color.blue.opacity(0.2) : Color.clear)
                                    .cornerRadius(10)
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(TouchFeedback())
                        }
                    }
                }
                
                Section {
                    Button(action: createTrip) {
                        HStack {
                            Spacer()
                            Image(systemName: "sparkles")
                            Text("Launch Adventure")
                                .bold()
                            Spacer()
                        }
                        .foregroundColor(isFormValid ? .blue : .gray)
                    }
                    .buttonStyle(TouchFeedback())
                    .disabled(!isFormValid)
                }
            }
            .navigationTitle("New Adventure")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
            }
            .sheet(isPresented: $showCalendar) {
                SmartCalendarSheet(
                    editingDateType: $editingDateType,
                    startDate: $startDate,
                    endDate: $endDate,
                    showCalendar: $showCalendar
                )
            }
        }
    }
    
    var isFormValid: Bool {
        !destination.isEmpty && Double(budget) != nil
    }
    
    func createTrip() {
        guard !destination.isEmpty, let budgetValue = Double(budget) else { return }
                
        // Auto-detect currency based on destination
        var widgetConfig = WidgetConfig()
        widgetConfig.targetCurrency = detectCurrency(for: destination)
        widgetConfig.temperatureUnit = detectTemperatureUnit(for: destination)
        
        let newTrip = Trip(
            destination: destination,
            startDate: startDate,
            endDate: endDate,
            budgetTotal: budgetValue,

            isActive: false, // Always start in PLANNING mode
            coverImageName: coverImage,
            widgetConfig: widgetConfig
        )
        
        store.trips.append(newTrip)
        dismiss()
    }
    
    // Auto-detect currency based on destination keywords
    func detectCurrency(for destination: String) -> String {
        let lower = destination.lowercased()
        
        if lower.contains("japan") || lower.contains("tokyo") || lower.contains("osaka") || lower.contains("kyoto") {
            return "JPY"
        } else if lower.contains("italy") || lower.contains("paris") || lower.contains("france") || lower.contains("germany") || lower.contains("spain") || lower.contains("rome") || lower.contains("berlin") {
            return "EUR"
        } else if lower.contains("london") || lower.contains("uk") || lower.contains("england") || lower.contains("scotland") {
            return "GBP"
        } else if lower.contains("canada") || lower.contains("toronto") || lower.contains("vancouver") {
            return "CAD"
        } else if lower.contains("australia") || lower.contains("sydney") || lower.contains("melbourne") {
            return "AUD"
        } else if lower.contains("mexico") || lower.contains("cancun") {
            return "MXN"
        }
        return "USD"
    }
    
    // Auto-detect temperature unit (Celsius for most of world, Fahrenheit for US)
    func detectTemperatureUnit(for destination: String) -> String {
        let lower = destination.lowercased()
        let usLocations = ["texas", "austin", "new york", "california", "los angeles", "chicago", "miami", "vegas", "seattle", "portland", "denver", "hawaii"]
        
        for loc in usLocations {
            if lower.contains(loc) {
                return "F"
            }
        }
        return "C" // Default to Celsius for international
    }
}

// MARK: - Smart Calendar Sheet
struct SmartCalendarSheet: View {
    @Binding var editingDateType: String
    @Binding var startDate: Date
    @Binding var endDate: Date
    @Binding var showCalendar: Bool
    
    var body: some View {
        NavigationView {
            VStack(spacing: 20) {
                // Header indicator
                HStack(spacing: 20) {
                    VStack {
                        Text("START")
                            .font(.caption).bold()
                            .foregroundColor(editingDateType == "start" ? .blue : .gray)
                        Circle()
                            .fill(editingDateType == "start" ? Color.blue : Color.gray.opacity(0.3))
                            .frame(width: 12, height: 12)
                    }
                    
                    Rectangle()
                        .fill(Color.gray.opacity(0.3))
                        .frame(width: 40, height: 2)
                    
                    VStack {
                        Text("END")
                            .font(.caption).bold()
                            .foregroundColor(editingDateType == "end" ? .blue : .gray)
                        Circle()
                            .fill(editingDateType == "end" ? Color.blue : Color.gray.opacity(0.3))
                            .frame(width: 12, height: 12)
                    }
                }
                .padding(.top, 20)
                
                Text(editingDateType == "start" ? "When does your trip start?" : "When does your trip end?")
                    .font(.headline)
                
                DatePicker(
                    "",
                    selection: editingDateType == "start" ? $startDate : $endDate,
                    in: editingDateType == "start" ? Date()... : startDate...,
                    displayedComponents: .date
                )
                .datePickerStyle(GraphicalDatePickerStyle())
                .padding(.horizontal)
                
                Spacer()
                
                HStack(spacing: 20) {
                    if editingDateType == "end" {
                        Button(action: {
                            editingDateType = "start"
                        }) {
                            Text("Back")
                                .foregroundColor(.gray)
                                .padding()
                        }
                    }
                    
                    Button(action: handleNext) {
                        Text(editingDateType == "start" ? "Next: End Date" : "Done")
                            .font(.headline)
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.blue)
                            .cornerRadius(12)
                    }
                }
                .padding(.horizontal)
                .padding(.bottom, 30)
            }
            .navigationBarTitleDisplayMode(.inline)
        }
    }
    
    func handleNext() {
        if editingDateType == "start" {
            if endDate <= startDate {
                endDate = startDate.addingTimeInterval(86400 * 7)
            }
            editingDateType = "end"
        } else {
            showCalendar = false
        }
    }
}
