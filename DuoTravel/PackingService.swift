import Foundation
import Supabase

struct PackingItem: Identifiable, Codable, Hashable {
    var id: UUID
    var tripId: UUID
    var itemName: String
    var isChecked: Bool
    var category: String
    var createdAt: Date
    
    enum CodingKeys: String, CodingKey {
        case id
        case tripId = "trip_id"
        case itemName = "item_name"
        case isChecked = "is_checked"
        case category
        case createdAt = "created_at"
    }
}

@MainActor
class PackingService: ObservableObject {
    @Published var items: [PackingItem] = []
    private let client = SupabaseManager.client
    
    // Fetch items for a trip and subscribe to changes
    func fetchItems(for tripId: UUID) async {
        do {
            let fetchedItems: [PackingItem] = try await client
                .from("packing_items")
                .select()
                .eq("trip_id", value: tripId)
                .order("created_at", ascending: true)
                .execute()
                .value
            
            DispatchQueue.main.async {
                self.items = fetchedItems
            }
            
            // Realtime subscription currently manual refresh for simplicity/stability in this phase,
            // or we can implement RealtimeChannel if needed later.
            // For now, simple fetch is robust.
            
        } catch {
            print("Error fetching packing items: \(error)")
        }
    }
    
    // Add multiple items at once (wizard)
    func addItems(_ names: [String], category: String, tripId: UUID) async {
        // Prepare bulk insert
        let newItems = names.map { name in
            [
                "trip_id": tripId.uuidString,
                "item_name": name,
                "is_checked": "false",
                "category": category
            ]
        }
        
        do {
            try await client
                .from("packing_items")
                .insert(newItems)
                .execute()
            
            await fetchItems(for: tripId) // Refresh
        } catch {
            print("Error adding packing items: \(error)")
        }
    }
    
    // Add single manual item
    func addItem(name: String, category: String = "General", tripId: UUID) async {
        await addItems([name], category: category, tripId: tripId)
    }
    
    // Toggle check status
    func toggleItem(_ item: PackingItem) async {
        // Optimistic update
        if let index = items.firstIndex(where: { $0.id == item.id }) {
            items[index].isChecked.toggle()
        }
        
        do {
            try await client
                .from("packing_items")
                .update(["is_checked": !item.isChecked])
                .eq("id", value: item.id)
                .execute()
            
            // No need to fetch if optimistic update works, but maybe to be safe?
            // await fetchItems(for: item.tripId)
        } catch {
            print("Error toggling item: \(error)")
            // Revert changes on error
            if let index = items.firstIndex(where: { $0.id == item.id }) {
                items[index].isChecked.toggle()
            }
        }
    }
    
    // Delete items
    func deleteItem(_ item: PackingItem) async {
        // Optimistic delete
        if let index = items.firstIndex(where: { $0.id == item.id }) {
            items.remove(at: index)
        }
        
        do {
            try await client
                .from("packing_items")
                .delete()
                .eq("id", value: item.id)
                .execute()
        } catch {
            print("Error deleting item: \(error)")
            await fetchItems(for: item.tripId) // Restore
        }
    }
    
    // Progress calculation
    func getProgress() -> Double {
        guard !items.isEmpty else { return 0.0 }
        let checkedCount = items.filter { $0.isChecked }.count
        return Double(checkedCount) / Double(items.count)
    }
    
    // Repack / Reset all items
    func resetAllItems(for tripId: UUID) async {
        // Optimistic update
        for i in items.indices {
            items[i].isChecked = false
        }
        
        do {
            try await client
                .from("packing_items")
                .update(["is_checked": false])
                .eq("trip_id", value: tripId.uuidString)
                .execute()
            
            print("✅ All items reset for repacking/return info")
        } catch {
            print("❌ Error resetting items: \(error)")
        }
    }
}
