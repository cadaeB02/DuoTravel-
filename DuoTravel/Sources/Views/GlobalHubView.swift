import SwiftUI

struct GlobalHubView: View {
    @ObservedObject var store: TripStore
    @EnvironmentObject var theme: ThemeManager
    @State private var selectedSegment = 0 // 0 = Budget, 1 = Notebook
    
    var totalSpent: Double { store.nonArchivedTrips.reduce(0) { $0 + $1.budgetSpent } }
    var totalBudget: Double { store.nonArchivedTrips.reduce(0) { $0 + $1.budgetTotal } }
    
    var body: some View {
        ZStack {
            Color.black.edgesIgnoringSafeArea(.all)
            
            VStack(spacing: 0) {
                // Header
                Text("Wallet & Notes")
                    .font(.largeTitle).bold().foregroundColor(.white)
                    .padding(.top, 40)
                    .padding(.bottom, 20)
                
                // Segment Picker
                Picker("View", selection: $selectedSegment) {
                    Text("Global Budget").tag(0)
                    Text("Global Notebook").tag(1)
                }
                .pickerStyle(SegmentedPickerStyle())
                .padding(.horizontal)
                .padding(.bottom, 20)
                
                if selectedSegment == 0 {
                    // --- BUDGET VIEW ---
                    ScrollView {
                        VStack(spacing: 20) {
                            // Big Total Card
                            GlassBox(height: 180) {
                                VStack(spacing: 12) {
                                    Text("TOTAL SPENT")
                                        .font(.caption).bold().foregroundColor(.gray)
                                    
                                    Text("$\(Int(totalSpent))")
                                        .font(.system(size: 56, weight: .bold))
                                        .foregroundColor(.white)
                                    
                                    // Progress Bar
                                    GeometryReader { geo in
                                        ZStack(alignment: .leading) {
                                            RoundedRectangle(cornerRadius: 4)
                                                .fill(Color.white.opacity(0.2))
                                                .frame(height: 8)
                                            
                                            RoundedRectangle(cornerRadius: 4)
                                                .fill(totalSpent < totalBudget ? Color.green : Color.red)
                                                .frame(width: min(geo.size.width * CGFloat(totalSpent / max(totalBudget, 1)), geo.size.width), height: 8)
                                        }
                                    }
                                    .frame(height: 8)
                                    
                                    Text("of $\(Int(totalBudget)) across all trips")
                                        .font(.caption).foregroundColor(.gray)
                                }
                            }
                            
                            // Breakdown by Trip
                            VStack(alignment: .leading, spacing: 12) {
                                Text("By Trip")
                                    .font(.headline)
                                    .foregroundColor(.gray)
                                
                                ForEach(store.nonArchivedTrips.filter { $0.budgetSpent > 0 }) { trip in
                                    GlassBox(height: 60) {
                                        HStack {
                                            Image(systemName: trip.coverImageName)
                                                .foregroundColor(theme.getAccentColor())
                                            
                                            Text(trip.destination)
                                                .foregroundColor(.white)
                                            
                                            Spacer()
                                            
                                            Text("$\(Int(trip.budgetSpent))")
                                                .font(.headline).bold()
                                                .foregroundColor(.white)
                                        }
                                    }
                                }
                                
                                if store.nonArchivedTrips.allSatisfy({ $0.budgetSpent == 0 }) {
                                    Text("No expenses tracked yet.")
                                        .foregroundColor(.gray)
                                        .padding(.vertical)
                                }
                            }
                            
                            Spacer(minLength: 100)
                        }
                        .padding()
                    }
                    
                } else {
                    // --- NOTEBOOK VIEW ---
                    ScrollView {
                        VStack(alignment: .leading, spacing: 25) {
                            ForEach(store.nonArchivedTrips) { trip in
                                // Only show trips that actually HAVE notes
                                if !trip.notes.isEmpty {
                                    VStack(alignment: .leading, spacing: 10) {
                                        // Folder Header
                                        HStack {
                                            Image(systemName: "folder.fill")
                                                .foregroundColor(theme.getAccentColor())
                                            Text(trip.destination)
                                                .font(.title3).bold()
                                                .foregroundColor(.white)
                                            Spacer()
                                            Text("\(trip.notes.count) items")
                                                .font(.caption).foregroundColor(.gray)
                                        }
                                        
                                        // The Notes inside the folder
                                        ScrollView(.horizontal, showsIndicators: false) {
                                            HStack(spacing: 12) {
                                                ForEach(trip.notes) { note in
                                                    ZStack {
                                                        RoundedRectangle(cornerRadius: 16)
                                                            .fill(.ultraThinMaterial)
                                                            .overlay(
                                                                RoundedRectangle(cornerRadius: 16)
                                                                    .fill(theme.getGlassColor())
                                                            )
                                                            .overlay(
                                                                RoundedRectangle(cornerRadius: 16)
                                                                    .stroke(colorForType(note.type).opacity(0.5), lineWidth: 1)
                                                            )
                                                        
                                                        VStack(alignment: .leading, spacing: 8) {
                                                            Text(note.type.rawValue.uppercased())
                                                                .font(.caption2).bold()
                                                                .foregroundColor(colorForType(note.type))
                                                            
                                                            Text(note.content)
                                                                .font(.caption).bold()
                                                                .foregroundColor(.white)
                                                                .lineLimit(4)
                                                            
                                                            Spacer()
                                                        }
                                                        .padding(12)
                                                    }
                                                    .frame(width: 150, height: 120)
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                            
                            // Fallback if no notes exist anywhere in active trips
                            if store.nonArchivedTrips.allSatisfy({ $0.notes.isEmpty }) {
                                VStack(spacing: 16) {
                                    Image(systemName: "note.text")
                                        .font(.system(size: 50))
                                        .foregroundColor(.gray)
                                    
                                    Text("No notes yet")
                                        .font(.headline)
                                        .foregroundColor(.white)
                                    
                                    Text("Go into a trip and use Quick Add to create Field Guide notes!")
                                        .font(.caption)
                                        .foregroundColor(.gray)
                                        .multilineTextAlignment(.center)
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.top, 60)
                            }
                            
                            Spacer(minLength: 100)
                        }
                        .padding()
                    }
                }
            }
        }
    }
    
    // Helper for Note Colors
    func colorForType(_ type: NoteType) -> Color {
        switch type {
        case .wishlist: return .green
        case .gem: return .purple
        case .logistic: return .orange
        }
    }
}
