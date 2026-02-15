import SwiftUI

struct ProfileView: View {
    @ObservedObject var store: TripStore
    @EnvironmentObject var theme: ThemeManager
    @EnvironmentObject var auth: AuthManager
    
    // Stats Calculations
    var tripsCount: Int { store.trips.filter { $0.isArchived }.count }
    var totalSpent: Double { store.trips.reduce(0) { $0 + $1.budgetSpent } }
    
    // Calculate total days on road for archived trips
    var daysTraveled: Int {
        store.trips.filter { $0.isArchived }.reduce(0) { total, trip in
            let components = Calendar.current.dateComponents([.day], from: trip.startDate, to: trip.endDate)
            return total + (components.day ?? 0)
        }
    }
    
    @State private var showThemeSettings = false
    @State private var showUserSearch = false
    @State private var adventureCount: Int = 0
    @State private var daysCount: Int = 0
    
    @StateObject private var friendService = FriendService()
    @StateObject private var tripService = TripService()
    
    private func fetchLiveStats() async {
        guard let user = SupabaseManager.client.auth.currentUser else { return }
        
        do {
            // 1. Get duo_id (if exists)
            struct ProfileData: Codable { let duo_id: UUID? }
            let profiles: [ProfileData] = try await SupabaseManager.client
                .from("profiles")
                .select("duo_id")
                .eq("id", value: user.id)
                .execute()
                .value
            
            guard let duoId = profiles.first?.duo_id else { return }
            
            // 2. Count adventures
            let countResponse = try await SupabaseManager.client
                .from("trips")
                .select("id", head: true, count: .exact)
                .eq("duo_id", value: duoId.uuidString)
                .execute()
            
            self.adventureCount = countResponse.count ?? 0
            
            // 3. Calculate days
            struct TripDates: Codable {
                let start_date: Date
                let end_date: Date
            }
            
            let trips: [TripDates] = try await SupabaseManager.client
                .from("trips")
                .select("start_date, end_date")
                .eq("duo_id", value: duoId.uuidString)
                .execute()
                .value
            
            self.daysCount = trips.reduce(0) { total, trip in
                let components = Calendar.current.dateComponents([.day], from: trip.start_date, to: trip.end_date)
                return total + (components.day ?? 0)
            }
            
        } catch {
            print("Error fetching live stats: \(error)")
        }
    }
    
    var body: some View {
        NavigationView {
            ZStack {
                // PREMIUM BACKGROUND
                MeshGradientView(color1: .black, color2: theme.getAccentColor().opacity(0.3))
                    .edgesIgnoringSafeArea(.all)
                
                ScrollView {
                    VStack(spacing: 32) {
                        
                        // 1. IDENTITY HEADER
                        VStack(spacing: 16) {
                            ZStack {
                                Circle()
                                    .fill(theme.getAccentColor().opacity(0.2))
                                    .frame(width: 100, height: 100)
                                
                                Image(systemName: "person.fill")
                                    .font(.system(size: 50))
                                    .foregroundColor(theme.getAccentColor())
                                    .shadow(color: theme.getAccentColor().opacity(0.4), radius: 10)
                            }
                            
                            VStack(spacing: 4) {
                                Text(friendService.currentUserProfile?.username ?? "Explorer")
                                    .font(.system(size: 28, weight: .bold, design: .rounded))
                                    .foregroundColor(.white)
                                
                                Text(SupabaseManager.client.auth.currentUser?.email ?? "traveler@duotravel.app")
                                    .font(.subheadline)
                                    .foregroundColor(.white.opacity(0.5))
                            }
                        }
                        .padding(.top, 40)
                        
                        // 2. STATS BAR
                        HStack(spacing: 16) {
                            StatBox(value: "\(adventureCount)", label: "Adventures")
                            StatBox(value: "\(daysCount)", label: "Days")
                            StatBox(value: "$\(Int(totalSpent))", label: "Spent")
                        }
                        .padding(.horizontal)
                        
                        // 3. PAST ADVENTURES (ARCHIVE SECTION)
                        VStack(alignment: .leading, spacing: 16) {
                            Text("Past Adventures")
                                .font(.system(size: 20, weight: .bold, design: .rounded))
                                .foregroundColor(.white)
                                .padding(.horizontal)
                            
                            let archivedTrips = store.trips.filter { $0.isArchived }
                            
                            if archivedTrips.isEmpty {
                                GlassBox(height: 100) {
                                    VStack {
                                        Image(systemName: "archivebox")
                                            .foregroundColor(.white.opacity(0.1))
                                        Text("No archived adventures yet")
                                            .font(.caption)
                                            .foregroundColor(.white.opacity(0.3))
                                    }
                                    .frame(maxWidth: .infinity)
                                }
                                .padding(.horizontal)
                            } else {
                                ScrollView(.horizontal, showsIndicators: false) {
                                    HStack(spacing: 16) {
                                        ForEach(archivedTrips) { trip in
                                            GlassBox(height: 120) {
                                                VStack(alignment: .leading, spacing: 8) {
                                                    HStack {
                                                        Image(systemName: trip.coverImageName)
                                                            .font(.headline)
                                                            .foregroundColor(theme.getAccentColor())
                                                        Spacer()
                                                        Button(action: { store.unarchiveTrip(trip) }) {
                                                            Image(systemName: "arrow.up.circle.fill")
                                                                .foregroundColor(theme.getAccentColor())
                                                        }
                                                    }
                                                    
                                                    Text(trip.destination)
                                                        .font(.subheadline).bold()
                                                        .foregroundColor(.white)
                                                    
                                                    Text(trip.dateString)
                                                        .font(.system(size: 10))
                                                        .foregroundColor(.white.opacity(0.4))
                                                    
                                                    Text("RESTORE")
                                                        .font(.system(size: 8, weight: .black))
                                                        .foregroundColor(theme.getAccentColor())
                                                        .padding(.horizontal, 6)
                                                        .padding(.vertical, 2)
                                                        .background(theme.getAccentColor().opacity(0.1))
                                                        .cornerRadius(4)
                                                }
                                                .padding()
                                            }
                                            .frame(width: 160)
                                        }
                                    }
                                    .padding(.horizontal)
                                }
                            }
                        }
                        
                        // 4. ACCOUNT & APP SECTION
                        VStack(spacing: 12) {
                            Text("Account & App")
                                .font(.headline)
                                .foregroundColor(.white.opacity(0.6))
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.horizontal)
                                .padding(.bottom, 4)

                            Button(action: { showThemeSettings = true }) {
                                GlassBox(height: 60) {
                                    HStack {
                                        Image(systemName: "paintbrush.fill")
                                            .foregroundColor(theme.getAccentColor())
                                        Text("Appearance & Theme")
                                            .foregroundColor(.white)
                                        Spacer()
                                        Circle()
                                            .fill(theme.getAccentColor())
                                            .frame(width: 16, height: 16)
                                            .shadow(color: theme.getAccentColor().opacity(0.5), radius: 5)
                                    }
                                    .padding(.horizontal)
                                }
                            }
                            .buttonStyle(PlainButtonStyle())
                            .padding(.horizontal)
                            
                            Button(action: { showUserSearch = true }) {
                                GlassBox(height: 60) {
                                    HStack {
                                        Image(systemName: "person.2.fill")
                                            .foregroundColor(.blue)
                                        Text("Find Partners")
                                            .foregroundColor(.white)
                                        Spacer()
                                        Image(systemName: "chevron.right")
                                            .font(.caption)
                                            .foregroundColor(.white.opacity(0.3))
                                    }
                                    .padding(.horizontal)
                                }
                            }
                            .buttonStyle(PlainButtonStyle())
                            .padding(.horizontal)
                        }
                        
                        // 5. DESTRUCTIVE ACTIONS
                        VStack(spacing: 16) {
                            Button(action: {
                                Task {
                                    await auth.signOut()
                                }
                            }) {
                                HStack {
                                    Image(systemName: "rectangle.portrait.and.arrow.right")
                                    Text("Log Out")
                                }
                                .frame(maxWidth: .infinity)
                            }
                            .buttonStyle(GlassButtonStyle(color: .red))
                        }
                        .padding(.horizontal, 40)
                        .padding(.top, 20)
                        
                        // VERSION INFO
                        VStack(spacing: 4) {
                            Text("DuoTravel")
                                .font(.caption).bold()
                                .foregroundColor(.white.opacity(0.2))
                            Text("Version 1.0 (TestFlight Beta)")
                                .font(.system(size: 10))
                                .foregroundColor(.white.opacity(0.15))
                        }
                        .padding(.top, 20)
                        
                        Spacer(minLength: 120)
                    }
                }
            }
            .navigationBarHidden(true)
            .sheet(isPresented: $showThemeSettings) {
                ThemeSettingsView()
                    .environmentObject(theme)
            }
            .sheet(isPresented: $showUserSearch) {
                UserSearchSheet(friendService: friendService)
                    .environmentObject(theme)
            }
            .onAppear {
                Task {
                    await friendService.fetchMyProfile()
                    await friendService.fetchFriends()
                    await tripService.fetchPendingInvites()
                    await fetchLiveStats()
                }
            }
        }
    }
}

// Helper Component for Stats
struct StatBox: View {
    @EnvironmentObject var theme: ThemeManager
    let value: String
    let label: String
    
    var body: some View {
        GlassBox(height: 80) {
            VStack {
                Text(value)
                    .font(.title2).bold()
                    .foregroundColor(.white)
                Text(label)
                    .font(.caption)
                    .foregroundColor(.gray)
            }
            .frame(maxWidth: .infinity)
        }
    }
}


