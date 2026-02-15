import SwiftUI

struct WidgetEditView: View {
    @Binding var config: WidgetConfig
    @Environment(\.dismiss) var dismiss
    
    let currencies = ["USD", "EUR", "JPY", "GBP", "CAD", "AUD", "CHF", "MXN"]
    
    var body: some View {
        NavigationView {
            Form {
                // SECTION 1: UNIT PREFERENCES
                Section(header: Text("Preferences")) {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Temperature")
                            .font(.subheadline)
                            .foregroundColor(.gray)
                        
                        Picker("Temperature", selection: $config.temperatureUnit) {
                            Text("°F").tag("F")
                            Text("°C").tag("C")
                        }
                        .pickerStyle(SegmentedPickerStyle())
                    }
                    
                    Picker("Currency", selection: $config.targetCurrency) {
                        ForEach(currencies, id: \.self) { iso in
                            Text(iso).tag(iso)
                        }
                    }
                }
                
                // SECTION 2: ACTIVE WIDGETS
                Section(header: Text("Active Dashboard Tiles (\(config.activeWidgets.count)/4)")) {
                    ForEach(config.activeWidgets) { widget in
                        HStack {
                            Image(systemName: widget.icon)
                                .foregroundColor(.blue)
                                .frame(width: 30)
                            Text(widget.rawValue)
                            Spacer()
                            Image(systemName: "line.3.horizontal")
                                .foregroundColor(.gray)
                        }
                    }
                    .onMove(perform: moveWidget)
                    .onDelete(perform: deleteWidget)
                }
                
                // SECTION 3: ADD MORE
                let availableWidgets = WidgetType.allCases.filter { !config.activeWidgets.contains($0) }
                
                if !availableWidgets.isEmpty {
                    Section(header: Text("Available Tiles")) {
                        ForEach(availableWidgets) { widget in
                            Button(action: {
                                withAnimation {
                                    if config.activeWidgets.count < 6 {
                                        config.activeWidgets.append(widget)
                                    }
                                }
                            }) {
                                HStack {
                                    Image(systemName: "plus.circle.fill")
                                        .foregroundColor(.green)
                                    Text("Add \(widget.rawValue)")
                                        .foregroundColor(.primary)
                                }
                            }
                            .disabled(config.activeWidgets.count >= 6)
                        }
                    }
                }
            }
            .navigationTitle("Customize Dashboard")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
            .environment(\.editMode, .constant(.active))
        }
    }
    
    func moveWidget(from source: IndexSet, to destination: Int) {
        config.activeWidgets.move(fromOffsets: source, toOffset: destination)
    }
    
    func deleteWidget(at offsets: IndexSet) {
        config.activeWidgets.remove(atOffsets: offsets)
    }
}
