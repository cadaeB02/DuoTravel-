import Foundation
import Supabase
import UIKit

class StorageService: ObservableObject {
    private let client = SupabaseManager.client
    
    struct Attachment: Identifiable, Codable {
        let id: UUID
        let tripId: UUID
        let filePath: String
        let fileName: String
        let uploadedBy: UUID
        let createdAt: Date
        
        // Helper to get full public URL
        var url: URL? {
             try? SupabaseManager.client.storage
                .from("trip_attachments")
                .getPublicURL(path: filePath)
        }
        
        enum CodingKeys: String, CodingKey {
            case id
            case tripId = "trip_id"
            case filePath = "file_path"
            case fileName = "file_name"
            case uploadedBy = "uploaded_by"
            case createdAt = "created_at"
        }
    }
    
    // Upload image to Supabase Storage + Insert row in DB
    func uploadImage(_ image: UIImage, for tripId: UUID) async throws {
        guard let data = image.jpegData(compressionQuality: 0.7) else { return }
        guard let userId = client.auth.currentUser?.id else { return }
        
        let fileName = "\(UUID().uuidString).jpg"
        let filePath = "\(tripId)/\(fileName)"
        
        // 1. Upload to Storage (Modern API: no File wrapper)
        try await client.storage
            .from("trip_attachments")
            .upload(filePath, data: data, options: FileOptions(cacheControl: "3600", upsert: false))
            
        // 2. Insert Record
        struct AttachmentInsert: Codable {
            let trip_id: UUID
            let file_path: String
            let file_name: String
            let uploaded_by: UUID
        }
        
        let insertData = AttachmentInsert(
            trip_id: tripId,
            file_path: filePath,
            file_name: "Ticket Upload", // Basic name for now
            uploaded_by: userId
        )
        
        try await client.from("attachments").insert(insertData).execute()
    }
    
    // Rename attachment
    func renameAttachment(id: UUID, newName: String) async throws {
        try await client
            .from("attachments")
            .update(["file_name": newName])
            .eq("id", value: id)
            .execute()
    }

    // Fetch attachments for a trip
    func fetchAttachments(for tripId: UUID) async throws -> [Attachment] {
        let attachments: [Attachment] = try await client
            .from("attachments")
            .select()
            .eq("trip_id", value: tripId)
            .order("created_at", ascending: false)
            .execute()
            .value
        
        return attachments
    }
}
