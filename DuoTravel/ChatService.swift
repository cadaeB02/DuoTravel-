import SwiftUI
import Supabase
import Foundation

// MARK: - Message Model
public enum MessageType: String, Codable {
    case text
    case system
}

public struct Message: Identifiable, Codable {
    public let id: UUID
    public let tripId: UUID
    public let senderId: UUID
    public let content: String
    public let createdAt: Date
    public let messageType: MessageType
    
    // UI Helpers
    public var isFromMe: Bool { senderId == SupabaseManager.client.auth.currentUser?.id }
    
    public enum CodingKeys: String, CodingKey {
        case id
        case tripId = "trip_id"
        case senderId = "sender_id"
        case content
        case createdAt = "created_at"
        case messageType = "message_type"
    }
}

// MARK: - Chat Service
@MainActor
public class ChatService: ObservableObject {
    @Published public var messagesByTrip: [UUID: [Message]] = [:]
    @Published public var isLoading = false
    @Published public var errorMessage: String?
    
    private let supabase = SupabaseManager.client
    private var channels: [UUID: RealtimeChannelV2] = [:]
    
    public init() {}
    
    public func fetchMessages(for tripId: UUID) async {
        guard !AppConfig.offlineMode else { return }
        isLoading = true
        errorMessage = nil
        do {
            let response: [Message] = try await supabase
                .from("messages")
                .select("*")
                .eq("trip_id", value: tripId.uuidString)
                .order("created_at", ascending: true)
                .execute()
                .value
            messagesByTrip[tripId] = response
            await subscribeToMessages(for: tripId)
        } catch {
            errorMessage = "Failed to load chat: \(error.localizedDescription)"
        }
        isLoading = false
    }
    
    public func sendMessage(tripId: UUID, content: String, type: MessageType = .text) async -> Bool {
        guard !AppConfig.offlineMode else { return true }
        guard !content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return false }
        guard let userId = supabase.auth.currentUser?.id else { return false }
        
        struct MessageInsert: Codable {
            let trip_id: UUID
            let sender_id: UUID
            let content: String
            let message_type: String
        }
        
        let insertData = MessageInsert(trip_id: tripId, sender_id: userId, content: content, message_type: type.rawValue)
        do {
            try await supabase.from("messages").insert(insertData).execute()
            return true
        } catch {
            return false
        }
    }
    
    private func subscribeToMessages(for tripId: UUID) async {
        guard channels[tripId] == nil else { return }
        let channel = supabase.realtimeV2.channel("chat-\(tripId.uuidString)")
        channels[tripId] = channel
        let insertionStream = channel.postgresChange(
            InsertAction.self,
            schema: "public",
            table: "messages"
        )
        do {
            try await channel.subscribeWithError()
            Task {
                for await action in insertionStream {
                    // Manual filter for the correct trip
                    if let newMessage = try? action.decodeRecord(as: Message.self, decoder: JSONDecoder()) {
                        if newMessage.tripId == tripId {
                            await MainActor.run {
                                var current = self.messagesByTrip[tripId] ?? []
                                if !current.contains(where: { $0.id == newMessage.id }) {
                                    current.append(newMessage)
                                    self.messagesByTrip[tripId] = current
                                }
                            }
                        }
                    }
                }
            }
        } catch {
            print("❌ Chat: Realtime subscription failed: \(error)")
        }
    }
}
