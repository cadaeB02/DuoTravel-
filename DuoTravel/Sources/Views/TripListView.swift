import SwiftUI

struct TripListView: View {
    @ObservedObject var store: TripStore
    @EnvironmentObject var theme: ThemeManager
    var onSelectTrip: (Trip) -> Void
    @State private var showAddTrip = false
    
    @StateObject private var friendService = FriendService()
    
    var body: some View {
        ZStack {
            Color.black.edgesIgnoringSafeArea(.all)
            
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    
                    // 1. HEADER
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Ready for takeoff,")
                                .font(.system(size: 16, weight: .medium, design: .rounded))
                                .foregroundColor(.white.opacity(0.5))
                            
                            Text(friendService.currentUserProfile?.username ?? "Explorer")
                                .font(.system(size: 34, weight: .black, design: .rounded))
                                .foregroundColor(.white)
                        }
                        Spacer()
                    }
                    .padding(.top, 40)
                    .onAppear {
                        Task { await friendService.fetchMyProfile() }
                    }
                    
                    // 2. ACTIVE & UPCOMING TRIPS
                    let activeTrips = store.trips.filter { !$0.isArchived }
                    
                    if activeTrips.isEmpty && store.trips.filter({ $0.isArchived }).isEmpty {
                        // PREVENT EMPTY STATE (GIVE IT WOW FACTOR)
                        VStack(spacing: 30) {
                            Spacer().frame(height: 40)
                            
                            ZStack {
                                Circle()
                                    .fill(Color.blue.opacity(0.1))
                                    .frame(width: 180, height: 180)
                                    .blur(radius: 20)
                                
                                Image(systemName: "paperplane.circle.fill")
                                    .font(.system(size: 100))
                                    .foregroundStyle(
                                        LinearGradient(
                                            colors: [theme.getAccentColor(), .purple],
                                            startPoint: .topLeading,
                                            endPoint: .bottomTrailing
                                        )
                                    )
                                    .shadow(color: theme.getAccentColor().opacity(0.4), radius: 20)
                            }
                            
                            VStack(spacing: 12) {
                                Text("Ready for takeoff?")
                                    .font(.title2).bold()
                                    .foregroundColor(.white)
                                
                                Text("Your first adventure is just\na few taps away. Let's plan it!")
                                    .multilineTextAlignment(.center)
                                    .foregroundColor(.white.opacity(0.5))
                                    .padding(.horizontal, 40)
                            }
                            
                            Button(action: { showAddTrip = true }) {
                                HStack {
                                    Image(systemName: "plus")
                                    Text("Plan New Adventure")
                                }
                                .frame(maxWidth: .infinity)
                            }
                            .buttonStyle(GlassButtonStyle())
                            .neonBlueGlow()
                            .padding(.horizontal, 40)
                            
                            Spacer()
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 60)
                    } else {
                        // TOP ACTION BUTTON (WHEN LIST NOT EMPTY)
                        Button(action: { showAddTrip = true }) {
                            HStack {
                                Image(systemName: "plus")
                                Text("Start New Adventure")
                            }
                            .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(GlassButtonStyle())
                        .neonBlueGlow()
                        .padding(.bottom, 8)

                        // Show active/upcoming trips
                        ForEach(activeTrips) { trip in
                            Button(action: { onSelectTrip(trip) }) {
                                GlassBox(height: 140) {
                                    HStack(spacing: 0) {
                                        // 1. IMAGE PLACEHOLDER AREA
                                        ZStack {
                                            RoundedRectangle(cornerRadius: 16)
                                                .fill(Color(white: 0.15))
                                            
                                            Image(systemName: (trip.destination.contains("Mountain") || trip.destination.contains("Hiking")) ? "mountain.2" : "map")
                                                .font(.system(size: 30))
                                                .foregroundColor(.white.opacity(0.1))
                                            
                                            // ICON OVERLAY
                                            VStack {
                                                Spacer()
                                                HStack {
                                                    Image(systemName: trip.coverImageName)
                                                        .font(.system(size: 14, weight: .bold))
                                                        .foregroundColor(.white)
                                                        .padding(8)
                                                        .background(.ultraThinMaterial)
                                                        .clipShape(Circle())
                                                    Spacer()
                                                }
                                                .padding(8)
                                            }
                                        }
                                        .frame(width: 100)
                                        .padding(10)
                                        
                                        // 2. CONTENT AREA
                                        VStack(alignment: .leading, spacing: 6) {
                                            HStack(spacing: 8) {
                                                Text(trip.destination)
                                                    .font(.title3).bold()
                                                    .foregroundColor(.white)
                                                    .minimumScaleFactor(0.5)
                                                    .lineLimit(1)
                                                
                                                if trip.isShared == true {
                                                    Image(systemName: "person.2.fill")
                                                        .font(.system(size: 8))
                                                        .foregroundColor(Color(hex: "#FFD700"))
                                                        .padding(6)
                                                        .background(Color(hex: "#FFD700").opacity(0.15))
                                                        .clipShape(Circle())
                                                }
                                            }
                                            
                                            Text(trip.dateString)
                                                .font(.caption)
                                                .bold()
                                                .foregroundColor(.white.opacity(0.4))
                                            
                                            HStack(spacing: 12) {
                                                Text("$\(Int(trip.budgetRemaining)) left")
                                                    .font(.system(size: 10, weight: .bold))
                                                    .foregroundColor(trip.budgetRemaining > 0 ? .green : .red)
                                                    .padding(.horizontal, 8)
                                                    .padding(.vertical, 4)
                                                    .background((trip.budgetRemaining > 0 ? Color.green : Color.red).opacity(0.1))
                                                    .cornerRadius(6)
                                                
                                                // COUNTDOWN TIMER
                                                if !trip.isActive, let days = trip.daysUntil {
                                                    HStack(spacing: 4) {
                                                        Image(systemName: "clock.fill")
                                                            .font(.system(size: 8))
                                                        Text("\(days) Days Until")
                                                            .font(.system(size: 10, weight: .black))
                                                    }
                                                    .padding(.horizontal, 8)
                                                    .padding(.vertical, 4)
                                                    .background(Color.blue.opacity(0.15))
                                                    .foregroundColor(.blue)
                                                    .cornerRadius(6)
                                                }
                                            }
                                        }
                                        .padding(.vertical, 16)
                                        .padding(.trailing, 16)
                                        Spacer()
                                        
                                        if trip.isActive {
                                            HStack(spacing: 6) {
                                                Circle()
                                                    .fill(Color.green)
                                                    .frame(width: 8, height: 8)
                                                Text("ACTIVE")
                                                    .font(.system(size: 10, weight: .black))
                                            }
                                            .padding(.horizontal, 10)
                                            .padding(.vertical, 6)
                                            .background(Color.green.opacity(0.2))
                                            .cornerRadius(20)
                                            .foregroundColor(.green)
                                        } else {
                                            Image(systemName: "chevron.right")
                                                .foregroundColor(.white.opacity(0.2))
                                        }
                                    }
                                }
                            }
                            .buttonStyle(PlainButtonStyle())
                        }
                    }
                    
                    // 3. (REMOVED) PAST ADVENTURES SECTION
                }
                .padding(.horizontal)
                .padding(.bottom, 100)
            }
            .refreshable {
                await store.syncAllTrips()
            }
        }
        .sheet(isPresented: $showAddTrip) {
            PlanTripView(store: store)
        }
    }
}
