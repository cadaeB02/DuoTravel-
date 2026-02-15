import Foundation
import Supabase

struct DuoInvite: Identifiable, Codable {
    let id: UUID
    let inviterId: UUID
    let inviteeEmail: String
    let status: String
    let createdAt: Date
    
    enum CodingKeys: String, CodingKey {
        case id
        case inviterId = "inviter_id"
        case inviteeEmail = "invitee_email"
        case status
        case createdAt = "created_at"
    }
}

@MainActor
class DuoManager: ObservableObject {
    @Published var pendingInvites: [DuoInvite] = []
    @Published var isLoading = false
    @Published var error: String?
    
    private var client: SupabaseClient { SupabaseManager.client }
    
    func sendInvite(to email: String) async {
        isLoading = true
        error = nil
        do {
            guard let user = client.auth.currentUser else { 
                self.error = "Not logged in"
                isLoading = false
                return 
            }
            
            let invite = [
                "inviter_id": user.id.uuidString,
                "invitee_email": email
            ]
            
            try await client.from("duo_invites").insert(invite).execute()
            isLoading = false
        } catch {
            self.error = "Failed to send invite: \(error.localizedDescription)"
            isLoading = false
        }
    }
    
    func checkForInvites() async {
        isLoading = true
        error = nil
        do {
            guard let user = client.auth.currentUser, let email = user.email else { 
                isLoading = false
                return 
            }
            
            let invites: [DuoInvite] = try await client.from("duo_invites")
                .select()
                .eq("invitee_email", value: email)
                .eq("status", value: "pending")
                .execute()
                .value
            
            self.pendingInvites = invites
            isLoading = false
        } catch {
            self.error = "Failed to check for invites: \(error.localizedDescription)"
            isLoading = false
        }
    }
    
    func acceptInvite(_ invite: DuoInvite) async {
        isLoading = true
        error = nil
        do {
            // Call the secure RPC function we defined in SQL
            try await client.rpc("accept_duo_invite", params: ["invite_id": invite.id.uuidString]).execute()
            
            // Refresh
            await checkForInvites()
            isLoading = false
        } catch {
            self.error = "Failed to accept invite: \(error.localizedDescription)"
            isLoading = false
        }
    }
}
