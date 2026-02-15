import SwiftUI

struct SpeedExpenseView: View {
    @ObservedObject var store: TripStore
    @EnvironmentObject var theme: ThemeManager
    @Environment(\.dismiss) var dismiss
    
    // State
    @State private var amount: String = ""
    @State private var selectedTrip: Trip?
    @State private var step: Int = 1 // 1 = Amount, 2 = Category
    @State private var showTripPicker = false
    
    let categories = ["Food", "Transport", "Stay", "Activity", "Shopping", "Other"]
    
    // Custom Numpad
    let keys = [
        ["1", "2", "3"],
        ["4", "5", "6"],
        ["7", "8", "9"],
        [".", "0", "⌫"]
    ]
    
    var body: some View {
        ZStack {
            Color.black.edgesIgnoringSafeArea(.all)
            
            VStack(spacing: 20) {
                
                // HEADER WITH GLASS BACK BUTTON
                HStack {
                    GlassBackButton(action: {
                        if step == 2 {
                            withAnimation(.spring()) { step = 1 }
                        } else {
                            dismiss()
                        }
                    })
                    Spacer()
                }
                .padding(.top, 40)
                .padding(.horizontal)
                
                // TRIP SELECTOR
                if let trip = selectedTrip {
                    Button(action: { showTripPicker = true }) {
                        HStack {
                            Image(systemName: trip.coverImageName)
                            Text(trip.destination)
                            Image(systemName: "chevron.down")
                        }
                        .font(.headline)
                        .foregroundColor(.gray)
                        .padding(.vertical, 12)
                        .padding(.horizontal, 20)
                        .background(Color.white.opacity(0.1))
                        .cornerRadius(20)
                    }
                } else {
                    VStack {
                        Text("No trips available")
                            .foregroundColor(.red)
                        Text("Create a trip first!")
                            .font(.caption)
                            .foregroundColor(.gray)
                    }
                }
                
                Spacer()
                
                // STEP 1: THE BIG NUMBERS
                if step == 1 {
                    VStack(spacing: 10) {
                        Text(amount.isEmpty ? "$0" : "$\(amount)")
                            .font(.system(size: 72, weight: .bold))
                            .foregroundColor(.white)
                            .lineLimit(1)
                            .minimumScaleFactor(0.5)
                        
                        Text("Enter Amount")
                            .foregroundColor(.gray)
                    }
                    .frame(height: 130)
                    
                    // THE NUMPAD
                    VStack(spacing: 12) {
                        ForEach(keys, id: \.self) { row in
                            HStack(spacing: 16) {
                                ForEach(row, id: \.self) { key in
                                    Button(action: { pressKey(key) }) {
                                        Circle()
                                            .fill(Color.white.opacity(0.1))
                                            .frame(width: 75, height: 75)
                                            .overlay(
                                                Group {
                                                    if key == "⌫" {
                                                        Image(systemName: "delete.left")
                                                            .font(.title2)
                                                            .foregroundColor(.white)
                                                    } else {
                                                        Text(key)
                                                            .font(.title).bold()
                                                            .foregroundColor(.white)
                                                    }
                                                }
                                            )
                                    }
                                }
                            }
                        }
                    }
                    
                    // NEXT BUTTON
                    Button(action: { withAnimation(.spring()) { step = 2 } }) {
                        Text("Next")
                            .font(.headline)
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .frame(height: 56)
                            .background(amount.isEmpty || selectedTrip == nil ? Color.gray : theme.getAccentColor())
                            .cornerRadius(16)
                    }
                    .disabled(amount.isEmpty || selectedTrip == nil)
                    .padding(.horizontal, 40)
                    .padding(.top, 20)
                }
                
                // STEP 2: QUICK CATEGORY (The "Why")
                if step == 2 {
                    VStack(spacing: 20) {
                        Text("$\(amount)")
                            .font(.system(size: 40, weight: .bold))
                            .foregroundColor(.gray)
                        
                        Text("What was this for?")
                            .font(.title2).bold()
                            .foregroundColor(.white)
                        
                        // CATEGORY GRID
                        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                            ForEach(categories, id: \.self) { cat in
                                Button(action: { saveExpense(category: cat) }) {
                                    ZStack {
                                        RoundedRectangle(cornerRadius: 16)
                                            .fill(.ultraThinMaterial)
                                            .overlay(
                                                RoundedRectangle(cornerRadius: 16)
                                                    .fill(theme.getGlassColor())
                                            )
                                            .overlay(
                                                RoundedRectangle(cornerRadius: 16)
                                                    .stroke(Color.white.opacity(0.1), lineWidth: 1)
                                            )
                                        
                                        VStack(spacing: 8) {
                                            Image(systemName: iconForCategory(cat))
                                                .font(.title)
                                            Text(cat)
                                                .font(.subheadline).fontWeight(.semibold)
                                        }
                                        .foregroundColor(.white)
                                    }
                                    .frame(height: 90)
                                }
                            }
                        }
                        .padding(.horizontal)
                    }
                }
                
                Spacer()
                
                // Cancel Button
                Button("Cancel") {
                    dismiss()
                }
                .foregroundColor(.gray)
                .padding(.bottom, 30)
            }
        }
        .onAppear {
            // AUTO-SELECT LOGIC
            if let active = store.trips.first(where: { $0.isActive }) {
                selectedTrip = active
            } else {
                selectedTrip = store.trips.first(where: { !$0.isArchived })
            }
        }
        // Trip Picker Sheet
        .sheet(isPresented: $showTripPicker) {
            TripPickerSheet(store: store, selectedTrip: $selectedTrip)
        }
    }
    
    // Numpad Logic
    func pressKey(_ key: String) {
        if key == "⌫" {
            if !amount.isEmpty { amount.removeLast() }
        } else if key == "." {
            if !amount.contains(".") { amount.append(".") }
        } else {
            // Prevent too many digits
            if amount.count < 7 { amount.append(key) }
        }
    }
    
    func iconForCategory(_ cat: String) -> String {
        switch cat {
        case "Food": return "fork.knife"
        case "Transport": return "tram.fill"
        case "Stay": return "bed.double.fill"
        case "Shopping": return "bag.fill"
        case "Activity": return "ticket.fill"
        default: return "circle.grid.2x2.fill"
        }
    }
    
    func saveExpense(category: String) {
        guard let cost = Double(amount), let trip = selectedTrip else { return }
        
        let newExpense = Expense(title: category, amount: cost, category: category, date: Date())
        store.addExpense(to: trip, expense: newExpense)
        
        dismiss()
    }
}

// MARK: - Trip Picker Sheet
struct TripPickerSheet: View {
    @ObservedObject var store: TripStore
    @Binding var selectedTrip: Trip?
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        NavigationView {
            List(store.trips.filter { !$0.isArchived }) { trip in
                Button(action: {
                    selectedTrip = trip
                    dismiss()
                }) {
                    HStack {
                        Image(systemName: trip.coverImageName)
                            .foregroundColor(.blue)
                        Text(trip.destination)
                        Spacer()
                        if selectedTrip?.id == trip.id {
                            Image(systemName: "checkmark")
                                .foregroundColor(.blue)
                        }
                    }
                }
            }
            .navigationTitle("Select Trip")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}
