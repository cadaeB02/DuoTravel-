import Foundation
import Supabase
import SwiftUI

// MARK: - Trip Member Insert Model
private struct TripMemberInsert: Codable {
    let tripId: UUID
    let userId: UUID
    let role: String
    let status: String
    let memberColor: String
    
    enum CodingKeys: String, CodingKey {
        case tripId = "trip_id"
        case userId = "user_id"
        case role
        case status
        case memberColor = "member_color"
    }
}

// MARK: - Trip Member Model (for fetching)
struct TripMember: Identifiable, Codable {
    let tripId: UUID
    let userId: UUID
    let role: String
    let status: String?
    let memberColor: String?
    let joinedAt: Date
    
    var id: UUID { tripId }
    
    enum CodingKeys: String, CodingKey {
        case tripId = "trip_id"
        case userId = "user_id"
        case role
        case status
        case memberColor = "member_color"
        case joinedAt = "joined_at"
    }
}

// MARK: - Pending Invite Model (for UI)
struct PendingInvite: Identifiable, Codable {
    let tripId: UUID
    let destination: String
    let inviterName: String?
    let memberColor: String?
    
    var id: UUID { tripId }
}

// MARK: - TripService
@MainActor
class TripService: ObservableObject {
    @Published var isLoading: Bool = false
    @Published var errorMessage: String?
    @Published var pendingInvites: [PendingInvite] = []
    @Published var currentUserId: UUID?
    
    private var supabase: SupabaseClient {
        SupabaseManager.client
    }
    
    // MARK: - Realtime
    private var tripsChannel: RealtimeChannelV2?
    var onDataChanged: (() -> Void)?
    
    // MARK: - Init
    init() {
        Task { 
            await fetchCurrentUser() 
            await subscribeToRealtimeChanges()
        }
    }
    
    private func subscribeToRealtimeChanges() async {
        guard !AppConfig.offlineMode else { return }
        
        // 1. Ensure Realtime is connected
        print("⚡️ Supabase Realtime: Attempting connection...")
        await supabase.realtimeV2.connect()
        
        // 2. Create a channel for the public schema using V2
        tripsChannel = supabase.realtimeV2.channel("public-changes")
        
        // 3. Listen for changes (these appear synchronous in your SDK version)
        let tripChanges = tripsChannel?.postgresChange(AnyAction.self, schema: "public", table: "trips")
        let memberChanges = tripsChannel?.postgresChange(AnyAction.self, schema: "public", table: "trip_members")
        let expenseChanges = tripsChannel?.postgresChange(AnyAction.self, schema: "public", table: "expenses")
        
        guard let tripsChannel = tripsChannel else { 
            print("❌ Supabase Realtime: Failed to create channel")
            return 
        }
        
        do {
            try await tripsChannel.subscribeWithError()
            print("⚡️ Supabase Realtime: Subscribed to trips, memberships, and expenses (V2)")
        } catch {
            print("❌ Supabase Realtime Subscription Error: \(error)")
        }
        
        // Handle changes in the background
        Task {
            if let tripChanges = tripChanges {
                for await _ in tripChanges {
                    print("⚡️ Realtime Trip Change Received!")
                    await MainActor.run { onDataChanged?() }
                }
            }
        }
        
        Task {
            if let memberChanges = memberChanges {
                for await _ in memberChanges {
                    print("⚡️ Realtime Member Change Received!")
                    await MainActor.run { onDataChanged?() }
                }
            }
        }

        Task {
            if let expenseChanges = expenseChanges {
                for await _ in expenseChanges {
                    print("⚡️ Realtime Expense Change Received!")
                    await MainActor.run { onDataChanged?() }
                }
            }
        }
    }
    
    @MainActor
    func fetchCurrentUser() async {
        currentUserId = supabase.auth.currentUser?.id
    }
    
    // MARK: - Color Generator
    private static let memberColors = [
        "#FF5733", "#33FF57", "#3357FF", "#FF33A1", "#FFD700",
        "#00CED1", "#FF6347", "#7B68EE", "#32CD32", "#FF69B4",
        "#4169E1", "#DC143C", "#00FA9A", "#FF4500", "#9370DB"
    ]
    
    private func randomMemberColor() -> String {
        TripService.memberColors.randomElement() ?? "#FF5733"
    }
    
    // MARK: - Add Member to Trip (with pending status)
    /// Invites a user to a trip with status='pending' and assigns a color
    func addMember(tripId: UUID, userId: UUID) async -> Bool {
        guard !AppConfig.offlineMode else {
            print("✅ [Offline] Added member \(userId) to trip \(tripId)")
            return true
        }
        
        isLoading = true
        errorMessage = nil
        
        do {
            // 1. Check if user is already a member to avoid duplicate key error
            let existingMembers = await getMembers(tripId: tripId)
            if existingMembers.contains(where: { $0.userId == userId }) {
                print("ℹ️ User \(userId) is already a member of trip \(tripId), skipping insert")
                isLoading = false
                return true
            }

            let memberInsert = TripMemberInsert(
                tripId: tripId,
                userId: userId,
                role: "editor",
                status: "pending",
                memberColor: randomMemberColor()
            )
            
            try await supabase
                .from("trip_members")
                .insert(memberInsert)
                .execute()
            
            print("✅ Invited member \(userId) to trip \(tripId) with pending status")
            isLoading = false
            return true
            
        } catch {
            errorMessage = "Failed to add member: \(error.localizedDescription)"
            print("❌ TripService.addMember error: \(error)")
            isLoading = false
            return false
        }
    }
    
    // MARK: - Respond to Invite
    /// Accept or decline a trip invitation
    func respondToInvite(tripId: UUID, accept: Bool) async -> Bool {
        guard !AppConfig.offlineMode else {
            print("✅ [Offline] Responded to invite: \(accept ? "accepted" : "declined")")
            return true
        }
        
        guard let userId = supabase.auth.currentUser?.id else {
            errorMessage = "Not logged in"
            return false
        }
        
        isLoading = true
        errorMessage = nil
        
        do {
            if accept {
                // Update status to 'accepted'
                try await supabase
                    .from("trip_members")
                    .update(["status": "accepted"])
                    .eq("trip_id", value: tripId.uuidString)
                    .eq("user_id", value: userId.uuidString)
                    .execute()
                
                print("✅ Accepted invite to trip \(tripId)")
            } else {
                // Delete the row
                try await supabase
                    .from("trip_members")
                    .delete()
                    .eq("trip_id", value: tripId.uuidString)
                    .eq("user_id", value: userId.uuidString)
                    .execute()
                
                print("✅ Declined invite to trip \(tripId)")
            }
            
            // Refresh pending invites
            await fetchPendingInvites()
            
            isLoading = false
            return true
            
        } catch {
            errorMessage = "Failed to respond: \(error.localizedDescription)"
            print("❌ TripService.respondToInvite error: \(error)")
            isLoading = false
            return false
        }
    }
    
    /// Remove yourself from a trip
    func leaveTrip(tripId: UUID) async -> Bool {
        guard !AppConfig.offlineMode else { return true }
        guard let userId = supabase.auth.currentUser?.id else { return false }
        
        do {
            try await supabase
                .from("trip_members")
                .delete()
                .eq("trip_id", value: tripId.uuidString)
                .eq("user_id", value: userId.uuidString)
                .execute()
            
            print("✅ Left trip \(tripId)")
            return true
        } catch {
            print("❌ Failed to leave trip: \(error)")
            return false
        }
    }
    
    // MARK: - Fetch Pending Invites
    /// Get all pending trip invitations for the current user
    func fetchPendingInvites() async {
        guard !AppConfig.offlineMode else {
            pendingInvites = []
            return
        }
        
        guard let userId = supabase.auth.currentUser?.id else {
            print("❌ fetchPendingInvites: Not logged in")
            return
        }
        
        do {
            // Simple query - just get pending memberships (no trips join needed)
            struct PendingRecord: Codable {
                let tripId: UUID
                let memberColor: String?
                
                enum CodingKeys: String, CodingKey {
                    case tripId = "trip_id"
                    case memberColor = "member_color"
                }
            }
            
            let records: [PendingRecord] = try await supabase
                .from("trip_members")
                .select("trip_id, member_color")
                .eq("user_id", value: userId.uuidString)
                .eq("status", value: "pending")
                .execute()
                .value
            
            pendingInvites = records.map { record in
                PendingInvite(
                    tripId: record.tripId,
                    destination: "Trip Invite", // Placeholder since trips aren't synced
                    inviterName: nil,
                    memberColor: record.memberColor ?? "#FF5733"
                )
            }
            
            print("📬 Found \(pendingInvites.count) pending invites")
            errorMessage = nil
            
        } catch {
            print("❌ TripService.fetchPendingInvites error: \(error)")
            errorMessage = "Fetch failed: \(error.localizedDescription)"
            pendingInvites = []
        }
    }
    
    // MARK: - Get Trip Members
    func getMembers(tripId: UUID) async -> [TripMember] {
        guard !AppConfig.offlineMode else {
            return []
        }
        
        do {
            let response: [TripMember] = try await supabase
                .from("trip_members")
                .select("trip_id, user_id, role, status, member_color, joined_at")
                .eq("trip_id", value: tripId.uuidString)
                .execute()
                .value
            
            return response
            
        } catch {
            print("❌ TripService.getMembers error: \(error)")
            return []
        }
    }
    
    // MARK: - Fetch Cloud Trips (Phase 2)
    /// Fetches all trips where the user is an 'accepted' member
    func fetchMyCloudTrips() async -> [Trip] {
        guard !AppConfig.offlineMode else { return [] }
        
        guard let userId = supabase.auth.currentUser?.id else {
            return []
        }
        
        do {
            // 1. Fetch Memberships first
            struct MemberRow: Codable {
                let trip_id: UUID
                let role: String
                let status: String?
            }
            
            let memberRows: [MemberRow] = try await supabase
                .from("trip_members")
                .select("trip_id, role, status")
                .eq("user_id", value: userId.uuidString)
                .execute()
                .value
            
            print("INFO: Found \(memberRows.count) memberships")
            
            guard !memberRows.isEmpty else {
                return []
            }
            
            // 2. Extract IDs and Fetch Trips
            let tripIds = memberRows.map { $0.trip_id.uuidString }
            
            struct CloudTripData: Codable {
                let id: UUID
                let destination: String
                let start_date: String
                let end_date: String
                let total_budget: Double
                let cover_image_name: String
                let is_active: Bool
                let is_archived: Bool
                let status: String
            }
            
            let tripsData: [CloudTripData] = try await supabase
                .from("trips")
                .select("*")
                .in("id", values: tripIds)
                .execute()
                .value
                
            print("INFO: Fetched \(tripsData.count) trip details")
            
            // 3. Fetch Expenses for these trips
            let expenses: [Expense] = try await supabase
                .from("expenses")
                .select("*")
                .in("trip_id", values: tripIds)
                .execute()
                .value
            
            let expensesByTrip = Dictionary(grouping: expenses, by: { $0.tripId })
            
            // 4. Fetch member statuses for these trips to determine isShared
            struct MemberStatus: Codable {
                let trip_id: UUID
                let status: String?
            }
            
            let allMemberships: [MemberStatus] = try await supabase
                .from("trip_members")
                .select("trip_id, status")
                .in("trip_id", values: tripIds)
                .execute()
                .value
            
            // A trip is only "gold" if it has > 1 accepted members
            let acceptedCountsByTrip = Dictionary(grouping: allMemberships.filter { $0.status == "accepted" || $0.status == nil }, by: { $0.trip_id })
                .mapValues { $0.count }
            
            // 5. Merge Data (Match Trip with Role, Member Count, and Expenses)
            let dateFormatter = DateFormatter()
            dateFormatter.dateFormat = "yyyy-MM-dd"
            
            let fetchedTrips: [Trip] = tripsData.compactMap { data in
                // Find corresponding membership to get role
                guard let membership = memberRows.first(where: { $0.trip_id == data.id }) else {
                    return nil
                }
                
                // Manual STATUS Filter (Client Side)
                let isAccepted = (membership.status == "accepted")
                let isOwner = (membership.role == "owner")
                
                if !isAccepted && !isOwner {
                    return nil
                }
                
                guard let start = dateFormatter.date(from: data.start_date),
                      let end = dateFormatter.date(from: data.end_date) else {
                    print("⚠️ Date parsing failed for \(data.destination)")
                    return nil
                }
                
                // A trip is shared if it has more than 1 member who has accepted
                let acceptedCount = acceptedCountsByTrip[data.id] ?? 1
                let isShared = acceptedCount > 1
                
                // Get expenses for this trip from the dictionary
                let tripExpenses = expensesByTrip[data.id] ?? []
                
                return Trip(
                    id: data.id,
                    destination: data.destination,
                    startDate: start,
                    endDate: end,
                    budgetTotal: data.total_budget,
                    isActive: data.is_active,
                    isArchived: data.is_archived,
                    status: data.status,
                    coverImageName: data.cover_image_name,
                    isShared: isShared,
                    expenses: tripExpenses
                )
            }
            
            print("✅ Successfully constructed \(fetchedTrips.count) trips")
            
            // Error messaging for debug UI
            if fetchedTrips.count == 0 && memberRows.count > 0 {
                if tripsData.isEmpty {
                    errorMessage = "No trips found. Start planning a new adventure!"
                } else {
                    errorMessage = "Found \(memberRows.count) pending invites. Check your inbox!"
                }
            } else {
                errorMessage = nil 
            }
            
            return fetchedTrips
            
        } catch {
            print("❌ fetchMyCloudTrips error: \(error)")
            errorMessage = "Cloud Sync Error: \(error.localizedDescription)"
            return []
        }
    }
}

