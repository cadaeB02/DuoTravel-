import Foundation
import Supabase

// MARK: - Companion Model (for UI display)
struct Companion: Identifiable, Codable {
    let id: UUID
    let username: String
    let avatarUrl: String?
    let addedAt: Date
    
    enum CodingKeys: String, CodingKey {
        case id
        case username
        case avatarUrl = "avatar_url"
        case addedAt = "created_at"
    }
}

// MARK: - Search Result Model
struct UserSearchResult: Identifiable, Codable {
    let id: UUID
    let username: String
    let avatarUrl: String?
    
    enum CodingKeys: String, CodingKey {
        case id
        case username
        case avatarUrl = "avatar_url"
    }
}

// MARK: - Friend Row (Supabase table shape)
private struct FriendRow: Codable {
    let id: UUID
    let userId: UUID
    let friendId: UUID
    let createdAt: Date
    
    enum CodingKeys: String, CodingKey {
        case id
        case userId = "user_id"
        case friendId = "friend_id"
        case createdAt = "created_at"
    }
}

// MARK: - Friend Insert (for adding)
private struct FriendInsert: Codable {
    let userId: UUID
    let friendId: UUID
    
    enum CodingKeys: String, CodingKey {
        case userId = "user_id"
        case friendId = "friend_id"
    }
}

// MARK: - FriendService
@MainActor
class FriendService: ObservableObject {
    @Published var companions: [Companion] = []
    @Published var searchResults: [UserSearchResult] = []
    @Published var currentUserProfile: UserSearchResult?
    @Published var isLoading: Bool = false
    @Published var errorMessage: String?
    
    private var supabase: SupabaseClient {
        SupabaseClient(
            supabaseURL: URL(string: Secrets.supaURL)!,
            supabaseKey: Secrets.supaKey
        )
    }
    
    // MARK: - Fetch Current User Profile
    func fetchMyProfile() async {
        guard !AppConfig.offlineMode else {
            currentUserProfile = UserSearchResult(id: UUID(), username: "Offline User", avatarUrl: nil)
            return
        }
        
        do {
            guard let user = supabase.auth.currentUser else { return }
            let userId = user.id
            
            do {
                let profile: UserSearchResult = try await supabase
                    .from("profiles")
                    .select("id, username, avatar_url")
                    .eq("id", value: userId)
                    .single()
                    .execute()
                    .value
                
                currentUserProfile = profile
            } catch {
                // Profile not found, let's try to create one from metadata
                print("⚠️ Profile not found, attempting to create from metadata...")
                
                let metadata = user.userMetadata
                let displayName = metadata["display_name"]?.value as? String ?? user.email?.split(separator: "@").first.map(String.init) ?? "Traveler"
                
                try await supabase
                    .from("profiles")
                    .insert(["id": userId.uuidString, "username": displayName])
                    .execute()
                
                // Fetch again to ensure everything is set correctly
                let newProfile: UserSearchResult = try await supabase
                    .from("profiles")
                    .select("id, username, avatar_url")
                    .eq("id", value: userId)
                    .single()
                    .execute()
                    .value
                
                currentUserProfile = newProfile
            }
        } catch {
            print("❌ Failed to fetch/create my profile: \(error)")
        }
    }
    
    // MARK: - Fetch Current User's Friends
    func fetchFriends() async {
        guard !AppConfig.offlineMode else {
            // Demo data for offline mode
            companions = [
                Companion(id: UUID(), username: "demo_user", avatarUrl: nil, addedAt: Date())
            ]
            return
        }
        
        isLoading = true
        errorMessage = nil
        
        do {
            guard let currentUserId = supabase.auth.currentUser?.id else {
                errorMessage = "Not logged in"
                isLoading = false
                return
            }
            
            // Simple query - just get friend_id from friends table
            struct FriendRecord: Codable {
                let friendId: UUID
                let createdAt: Date
                
                enum CodingKeys: String, CodingKey {
                    case friendId = "friend_id"
                    case createdAt = "created_at"
                }
            }
            
            let friendRecords: [FriendRecord] = try await supabase
                .from("friends")
                .select("friend_id, created_at")
                .eq("user_id", value: currentUserId.uuidString)
                .execute()
                .value
            
            // Now fetch the profiles for each friend
            var fetchedCompanions: [Companion] = []
            for record in friendRecords {
                do {
                    let profiles: [UserSearchResult] = try await supabase
                        .from("profiles")
                        .select("id, username, avatar_url")
                        .eq("id", value: record.friendId.uuidString)
                        .limit(1)
                        .execute()
                        .value
                    
                    if let profile = profiles.first {
                        fetchedCompanions.append(Companion(
                            id: profile.id,
                            username: profile.username,
                            avatarUrl: profile.avatarUrl,
                            addedAt: record.createdAt
                        ))
                    }
                } catch {
                    print("Failed to fetch profile for friend \(record.friendId): \(error)")
                }
            }
            
            companions = fetchedCompanions
            
        } catch {
            errorMessage = "Failed to fetch friends: \(error.localizedDescription)"
            print("❌ FriendService.fetchFriends error: \(error)")
        }
        
        isLoading = false
    }
    
    // MARK: - Search Users by Username/Email
    func searchUsers(query: String) async {
        guard !query.isEmpty else {
            searchResults = []
            return
        }
        
        guard !AppConfig.offlineMode else {
            // Demo search results for offline mode
            searchResults = [
                UserSearchResult(id: UUID(), username: "traveler_jane", avatarUrl: nil),
                UserSearchResult(id: UUID(), username: "adventure_joe", avatarUrl: nil)
            ]
            return
        }
        
        isLoading = true
        errorMessage = nil
        
        do {
            guard let currentUserId = supabase.auth.currentUser?.id else {
                errorMessage = "Not logged in"
                isLoading = false
                return
            }
            
            // Search profiles by username (case-insensitive)
            let response: [UserSearchResult] = try await supabase
                .from("profiles")
                .select("id, username, avatar_url")
                .ilike("username", pattern: "%\(query)%")
                .neq("id", value: currentUserId.uuidString) // Exclude self
                .limit(20)
                .execute()
                .value
            
            // Filter out users who are already friends
            let friendIds = Set(companions.map { $0.id })
            searchResults = response.filter { !friendIds.contains($0.id) }
            
        } catch {
            errorMessage = "Search failed: \(error.localizedDescription)"
            print("❌ FriendService.searchUsers error: \(error)")
        }
        
        isLoading = false
    }
    
    // MARK: - Add Friend
    func addFriend(userId: UUID) async -> Bool {
        guard !AppConfig.offlineMode else {
            // Simulate adding in offline mode
            if let user = searchResults.first(where: { $0.id == userId }) {
                let newCompanion = Companion(
                    id: user.id,
                    username: user.username,
                    avatarUrl: user.avatarUrl,
                    addedAt: Date()
                )
                companions.append(newCompanion)
                searchResults.removeAll { $0.id == userId }
            }
            return true
        }
        
        isLoading = true
        errorMessage = nil
        
        do {
            guard let currentUserId = supabase.auth.currentUser?.id else {
                errorMessage = "Not logged in"
                isLoading = false
                return false
            }
            
            let friendInsert = FriendInsert(userId: currentUserId, friendId: userId)
            
            try await supabase
                .from("friends")
                .insert(friendInsert)
                .execute()
            
            // Refresh friends list
            await fetchFriends()
            
            // Remove from search results
            searchResults.removeAll { $0.id == userId }
            
            isLoading = false
            return true
            
        } catch {
            errorMessage = "Failed to add friend: \(error.localizedDescription)"
            print("❌ FriendService.addFriend error: \(error)")
            isLoading = false
            return false
        }
    }
    
    // MARK: - Remove Friend
    func removeFriend(userId: UUID) async -> Bool {
        guard !AppConfig.offlineMode else {
            companions.removeAll { $0.id == userId }
            return true
        }
        
        isLoading = true
        errorMessage = nil
        
        do {
            guard let currentUserId = supabase.auth.currentUser?.id else {
                errorMessage = "Not logged in"
                isLoading = false
                return false
            }
            
            try await supabase
                .from("friends")
                .delete()
                .eq("user_id", value: currentUserId.uuidString)
                .eq("friend_id", value: userId.uuidString)
                .execute()
            
            companions.removeAll { $0.id == userId }
            
            isLoading = false
            return true
            
        } catch {
            errorMessage = "Failed to remove friend: \(error.localizedDescription)"
            print("❌ FriendService.removeFriend error: \(error)")
            isLoading = false
            return false
        }
    }
}
