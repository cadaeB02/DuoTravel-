import SwiftUI

struct AddTripMemberSheet: View {
    let tripId: UUID
    let store: TripStore
    @ObservedObject var friendService: FriendService
    @StateObject private var tripService = TripService()
    @EnvironmentObject var theme: ThemeManager
    @Environment(\.dismiss) var dismiss
    
    @State private var addingUserId: UUID?
    @State private var addedUserIds: Set<UUID> = []
    @State private var existingMemberIds: Set<UUID> = []
    
    // Explicit init to work around Swift memberwise init issues with property wrappers
    init(tripId: UUID, store: TripStore, friendService: FriendService) {
        self.tripId = tripId
        self.store = store
        self._friendService = ObservedObject(wrappedValue: friendService)
    }
    
    var body: some View {
        NavigationView {
            ZStack {
                Color.black.edgesIgnoringSafeArea(.all)
                
                VStack(spacing: 20) {
                    GlassBox(height: 60) {
                        HStack {
                            Image(systemName: "person.badge.plus")
                                .foregroundColor(theme.getAccentColor())
                            Text("Add a companion to this trip")
                                .foregroundColor(.white)
                            Spacer()
                        }
                    }
                    .padding(.horizontal)
                    
                    if friendService.isLoading {
                        Spacer()
                        ProgressView()
                            .progressViewStyle(CircularProgressViewStyle(tint: .white))
                        Spacer()
                    } else if friendService.companions.isEmpty {
                        Spacer()
                        VStack(spacing: 16) {
                            Image(systemName: "person.2.slash")
                                .font(.system(size: 60))
                                .foregroundColor(.gray)
                            Text("No Companions Yet")
                                .font(.title2).bold()
                                .foregroundColor(.white)
                            Text("Go to Profile to add companions first")
                                .font(.subheadline)
                                .foregroundColor(.gray)
                                .multilineTextAlignment(.center)
                            Button(action: { dismiss() }) {
                                Text("Got it")
                                    .font(.headline)
                                    .foregroundColor(.black)
                                    .padding(.horizontal, 32)
                                    .padding(.vertical, 12)
                                    .background(theme.getAccentColor())
                                    .cornerRadius(12)
                            }
                            .padding(.top, 8)
                        }
                        .padding()
                        Spacer()
                    } else {
                        ScrollView {
                            LazyVStack(spacing: 12) {
                                let availableCompanions = friendService.companions.filter { 
                                    !existingMemberIds.contains($0.id) && $0.id != tripService.currentUserId 
                                }
                                
                                if availableCompanions.isEmpty {
                                    Text("All companions are already in this trip")
                                        .foregroundColor(.gray)
                                        .padding(.top, 20)
                                } else {
                                    ForEach(availableCompanions) { companion in
                                        CompanionRow(
                                            companion: companion,
                                            isAdding: addingUserId == companion.id,
                                            isAdded: addedUserIds.contains(companion.id),
                                            theme: theme
                                        ) {
                                            await addCompanion(companion)
                                        }
                                    }
                                }
                            }
                            .padding(.horizontal)
                        }
                    }
                    
                    if let error = tripService.errorMessage {
                        Text(error)
                            .font(.caption)
                            .foregroundColor(.red)
                            .padding(.horizontal)
                    }
                }
                .padding(.top)
            }
            .navigationTitle("Add to Trip")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") { dismiss() }
                        .foregroundColor(theme.getAccentColor())
                }
            }
        }
        .onAppear {
            Task { 
                await friendService.fetchFriends()
                let members = await tripService.getMembers(tripId: tripId)
                existingMemberIds = Set(members.map { $0.userId })
                // Also get current user ID to filter self
                await tripService.fetchCurrentUser()
            }
        }
    }
    
    private func addCompanion(_ companion: Companion) async {
        addingUserId = companion.id
        
        // IMPORTANT: Sync trip to Supabase first to satisfy foreign key constraint
        if let error = await store.ensureTripSynced(tripId: tripId) {
            // If sync fails (e.g. RLS error), stop and show error
            tripService.errorMessage = "Sync Error: \(error.localizedDescription)"
            addingUserId = nil
            return
        }
        
        let success = await tripService.addMember(tripId: tripId, userId: companion.id)
        addingUserId = nil
        if success { 
            addedUserIds.insert(companion.id)
            existingMemberIds.insert(companion.id) // Update locally to hide row immediately
        }
    }
}

struct CompanionRow: View {
    let companion: Companion
    let isAdding: Bool
    let isAdded: Bool
    let theme: ThemeManager
    let onAdd: () async -> Void
    
    var body: some View {
        HStack(spacing: 12) {
            Circle()
                .fill(theme.getAccentColor().opacity(0.3))
                .frame(width: 50, height: 50)
                .overlay(
                    Text(String(companion.username.prefix(1)).uppercased())
                        .font(.title2).bold()
                        .foregroundColor(theme.getAccentColor())
                )
            
            Text(companion.username)
                .font(.headline)
                .foregroundColor(.white)
            
            Spacer()
            
            if isAdded {
                HStack(spacing: 4) {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(.green)
                    Text("Added")
                        .font(.caption)
                        .foregroundColor(.green)
                }
            } else {
                Button(action: { Task { await onAdd() } }) {
                    if isAdding {
                        ProgressView()
                            .progressViewStyle(CircularProgressViewStyle(tint: .white))
                            .frame(width: 80, height: 32)
                    } else {
                        Text("Add to Trip")
                            .font(.caption).bold()
                            .foregroundColor(.black)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(theme.getAccentColor())
                            .cornerRadius(8)
                    }
                }
                .disabled(isAdding)
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(.ultraThinMaterial)
                .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.white.opacity(0.1), lineWidth: 1))
        )
    }
}
