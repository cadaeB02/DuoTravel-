import SwiftUI

struct AddDataView: View {
    @Environment(\.dismiss) var dismiss
    var trip: Trip
    var defaultToNote: Bool = false
    var onAddExpense: (Expense) -> Void
    var onAddNote: (TripNote) -> Void
    
    @State private var mode: String = "Expense"
    
    // Expense Inputs
    @State private var title: String = ""
    @State private var amount: String = ""
    @State private var category: String = "Food"
    let categories = ["Food", "Transport", "Stay", "Activity", "Other"]
    
    // Note Inputs
    @State private var noteContent: String = ""
    @State private var noteType: NoteType = .wishlist
    
    @StateObject private var friendService = FriendService()
    @EnvironmentObject var theme: ThemeManager
    @FocusState private var isTitleFocused: Bool
    @FocusState private var isAmountFocused: Bool
    @FocusState private var isNoteFocused: Bool
    
    var body: some View {
        NavigationView {
            ZStack {
                // PREMIUM BACKGROUND
                MeshGradientView(color1: .black, color2: theme.getAccentColor().opacity(0.3))
                    .edgesIgnoringSafeArea(.all)
                
                ScrollView {
                    VStack(spacing: 32) {
                        
                        // 1. THE SWITCHER (Segmented Control Polish)
                        Picker("Type", selection: $mode) {
                            Text("Expense").tag("Expense")
                            Text("Note").tag("Note")
                        }
                        .pickerStyle(SegmentedPickerStyle())
                        .padding(.top, 40)
                        
                        // 2. DYNAMIC FORM FIELDS
                        if mode == "Expense" {
                            VStack(alignment: .leading, spacing: 20) {
                                Text("New Expense")
                                    .font(.system(size: 24, weight: .bold, design: .rounded))
                                    .foregroundColor(.white)
                                
                                GlassBox(height: 60) {
                                    TextField("What was it?", text: $title)
                                        .focused($isTitleFocused)
                                        .font(.body)
                                        .foregroundColor(.white)
                                        .padding(.horizontal)
                                        .focusableBox(isFocused: $isTitleFocused)
                                }
                                
                                GlassBox(height: 60) {
                                    HStack {
                                        Text("$")
                                            .font(.headline)
                                            .foregroundColor(theme.getAccentColor())
                                        TextField("0.00", text: $amount)
                                            .focused($isAmountFocused)
                                            .keyboardType(.decimalPad)
                                            .font(.title3.bold())
                                            .foregroundColor(.white)
                                            .focusableBox(isFocused: $isAmountFocused)
                                    }
                                    .padding(.horizontal)
                                }
                                
                                VStack(alignment: .leading, spacing: 12) {
                                    Text("Category")
                                        .font(.caption).bold()
                                        .foregroundColor(.white.opacity(0.5))
                                    
                                    ScrollView(.horizontal, showsIndicators: false) {
                                        HStack(spacing: 12) {
                                            ForEach(categories, id: \.self) { cat in
                                                Button(action: { category = cat }) {
                                                    Text(cat)
                                                        .font(.subheadline).bold()
                                                        .padding(.horizontal, 20)
                                                        .padding(.vertical, 10)
                                                        .background(category == cat ? theme.getAccentColor() : .white.opacity(0.05))
                                                        .foregroundColor(category == cat ? .black : .white)
                                                        .clipShape(Capsule())
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        } else {
                            VStack(alignment: .leading, spacing: 20) {
                                Text("New Field Note")
                                    .font(.system(size: 24, weight: .bold, design: .rounded))
                                    .foregroundColor(.white)
                                
                                GlassBox(height: 140) {
                                    TextField("Type your note here...", text: $noteContent, axis: .vertical)
                                        .focused($isNoteFocused)
                                        .lineLimit(3...6)
                                        .font(.body)
                                        .foregroundColor(.white)
                                        .padding()
                                        .focusableBox(isFocused: $isNoteFocused)
                                }
                                
                                VStack(alignment: .leading, spacing: 12) {
                                    Text("Type")
                                        .font(.caption).bold()
                                        .foregroundColor(.white.opacity(0.5))
                                    
                                    HStack(spacing: 12) {
                                        ForEach(NoteType.allCases, id: \.self) { type in
                                            Button(action: { noteType = type }) {
                                                Text(type.rawValue)
                                                    .font(.subheadline).bold()
                                                    .padding(.horizontal, 16)
                                                    .padding(.vertical, 10)
                                                    .background(noteType == type ? Color.blue : .white.opacity(0.05))
                                                    .foregroundColor(.white)
                                                    .clipShape(Capsule())
                                            }
                                        }
                                    }
                                }
                            }
                        }
                        
                        Spacer(minLength: 20)
                        
                        // 3. SAVE BUTTON
                        Button(action: saveData) {
                            HStack {
                                Image(systemName: mode == "Expense" ? "plus.circle.fill" : "note.text.badge.plus")
                                Text("Add to \(trip.destination)")
                            }
                            .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(GlassButtonStyle(color: isValid ? theme.getAccentColor() : .gray))
                        .disabled(!isValid)
                        
                        Spacer(minLength: 120)
                    }
                    .padding(.horizontal)
                }
                
                // Custom Glass X Close Button
                VStack {
                    HStack {
                        Spacer()
                        Button(action: { dismiss() }) {
                            ZStack {
                                Circle()
                                    .fill(.ultraThinMaterial)
                                    .frame(width: 40, height: 40)
                                    .shadow(color: .black.opacity(0.2), radius: 3)
                                    .overlay(
                                        Circle()
                                            .stroke(Color.white.opacity(0.1), lineWidth: 1)
                                    )
                                Image(systemName: "xmark")
                                    .font(.headline)
                                    .foregroundColor(.white)
                            }
                            .contentShape(Circle()) // Extra hit area safety
                        }
                        .padding(.trailing, 20)
                        .padding(.top, 20)
                    }
                    Spacer()
                }
            }
            .navigationBarHidden(true)
            .onAppear {
                if defaultToNote {
                    mode = "Note"
                }
                Task {
                    await friendService.fetchMyProfile()
                }
            }
        }
    }
    
    var isValid: Bool {
        if mode == "Expense" {
            return !title.isEmpty && Double(amount) != nil
        } else {
            return !noteContent.isEmpty
        }
    }
    
    func saveData() {
        let userId = friendService.currentUserProfile?.id
        let userName = friendService.currentUserProfile?.username
        
        if mode == "Expense" {
            if let cost = Double(amount), !title.isEmpty {
                let newExpense = Expense(
                    id: UUID(),
                    tripId: trip.id,
                    title: title, 
                    amount: cost, 
                    category: category, 
                    date: Date(),
                    userId: userId,
                    userName: userName
                )
                onAddExpense(newExpense)
                dismiss()
            }
        } else {
            if !noteContent.isEmpty {
                let newNote = TripNote(
                    content: noteContent, 
                    type: noteType, 
                    date: Date()
                )
                onAddNote(newNote)
                dismiss()
            }
        }
    }
}
