import Foundation
import Supabase

// 1. Ensure Expense is Codable
struct Expense: Identifiable, Codable {
    let id: UUID
    let tripId: UUID? // NEW: Track which trip this belongs to
    var title: String
    var amount: Double
    var category: String
    var date: Date
    var userId: UUID? // Who paid (Supabase ID)
    var userName: String? // Name for display
    
    init(id: UUID = UUID(), tripId: UUID? = nil, title: String, amount: Double, category: String, date: Date, userId: UUID? = nil, userName: String? = nil) {
        self.id = id
        self.tripId = tripId
        self.title = title
        self.amount = amount
        self.category = category
        self.date = date
        self.userId = userId
        self.userName = userName
    }
    
    enum CodingKeys: String, CodingKey {
        case id
        case tripId = "trip_id"
        case title, amount, category, date
        case userId = "paid_by" // Mapping local userId to DB paid_by
        case userName = "user_name"
    }
}

// 2. Ensure Note is Codable
enum NoteType: String, Codable, CaseIterable {
    case wishlist = "Wishlist"
    case gem = "Local Gem"
    case logistic = "Logistics"
}

struct TripNote: Identifiable, Codable {
    let id: UUID
    var content: String
    var type: NoteType
    var date: Date
    
    init(id: UUID = UUID(), content: String, type: NoteType, date: Date) {
        self.id = id
        self.content = content
        self.type = type
        self.date = date
    }
}

// 3. Ensure Trip is Codable
struct Trip: Identifiable, Codable {
    let id: UUID
    var destination: String
    var startDate: Date
    var endDate: Date
    var budgetTotal: Double
    var isActive: Bool 
    var isArchived: Bool
    var status: String // upcoming, active, completed, archived
    var coverImageName: String 
    var isShared: Bool? = false // NEW: Track if this is a group trip
    
    // NEW: Dashboard Header Photo
    var coverPhotoData: Data?
    var coverPhotoURL: String?
    
    var expenses: [Expense]
    var notes: [TripNote]
    var widgetConfig: WidgetConfig // NEW: Dashboard widget settings
    
    enum CodingKeys: String, CodingKey {
        case id, destination, status, expenses, notes, widgetConfig
        case isArchived = "is_archived"
        case startDate = "start_date"
        case endDate = "end_date"
        case budgetTotal = "budget_total"
        case isActive = "is_active"
        case coverImageName = "cover_image_name"
        case isShared = "is_shared"
        case coverPhotoURL = "cover_photo_url"
        // coverPhotoData is local only / stored in vault, not mapped to direct column yet
    }
    
    // Helpers
    var budgetSpent: Double { expenses.reduce(0) { $0 + $1.amount } }
    var budgetRemaining: Double { budgetTotal - budgetSpent }
    
    var dateString: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM d"
        return "\(formatter.string(from: startDate)) - \(formatter.string(from: endDate))"
    }
    
    var daysUntil: Int? {
        let calendar = Calendar.current
        let startOfToday = calendar.startOfDay(for: Date())
        let startOfTrip = calendar.startOfDay(for: startDate)
        
        // Only return if trip is in the future
        if startOfTrip > startOfToday {
            let components = calendar.dateComponents([.day], from: startOfToday, to: startOfTrip)
            return components.day
        }
        return nil
    }
    
    // Init
    init(id: UUID = UUID(), destination: String, startDate: Date, endDate: Date, budgetTotal: Double, isActive: Bool, isArchived: Bool = false, status: String = "upcoming", coverImageName: String, isShared: Bool = false, coverPhotoData: Data? = nil, coverPhotoURL: String? = nil, expenses: [Expense] = [], notes: [TripNote] = [], widgetConfig: WidgetConfig = WidgetConfig()) {
        self.id = id
        self.destination = destination
        self.startDate = startDate
        self.endDate = endDate
        self.budgetTotal = budgetTotal
        self.isActive = isActive
        self.isArchived = isArchived
        self.status = status
        self.coverImageName = coverImageName
        self.isShared = isShared
        self.coverPhotoData = coverPhotoData
        self.coverPhotoURL = coverPhotoURL
        self.expenses = expenses
        self.notes = notes
        self.widgetConfig = widgetConfig
    }
}

// 4. The Vault - TripStore with Persistence
@MainActor
class TripStore: ObservableObject {
    @Published var trips: [Trip] = [] {
        didSet {
            saveData()
        }
    }
    
    var nonArchivedTrips: [Trip] {
        trips.filter { !$0.isArchived }
    }
    
    private var fileURL: URL {
        // Get current user ID for per-user storage
        let supabase = SupabaseClient(
            supabaseURL: URL(string: Secrets.supaURL)!,
            supabaseKey: Secrets.supaKey
        )
        let userId = supabase.auth.currentUser?.id.uuidString ?? "local"
        let fileName = "duotravel_vault_\(userId).json"
        let paths = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)
        return paths[0].appendingPathComponent(fileName)
    }
    
    init() {
        print("📂 TripStore: Initializing and loading data...")
        loadData()
        
        // Setup realtime callback
        tripService.onDataChanged = { [weak self] in
            print("🔔 TripStore: Received notification of remote change!")
            Task { @MainActor in
                print("🔄 TripStore: Starting reload...")
                self?.loadData()
            }
        }
    }
    
    // MARK: - THE VAULT (Load/Save)
    
    private func saveData() {
        do {
            let data = try JSONEncoder().encode(trips)
            try data.write(to: fileURL)
            print("💾 Vault: Saved \(trips.count) trips to \(fileURL.lastPathComponent)")
        } catch {
            print("❌ Vault Save Error: \(error.localizedDescription)")
        }
    }
    
    // Use TripService for cloud fetching
    private let tripService = TripService()

    private func loadData() {
        // 1. Load Local Data
        var localTrips: [Trip] = []
        do {
            let data = try Data(contentsOf: fileURL)
            localTrips = try JSONDecoder().decode([Trip].self, from: data)
            print("📂 Vault: Loaded \(localTrips.count) trips from disk.")
        } catch {
            print("⚠️ Vault: No saved data found. Starting fresh.")
        }
        
        // 2. Load Cloud Data (if online)
        Task {
            let cloudTrips = await tripService.fetchMyCloudTrips()
            
            await MainActor.run {
                print("☁️ TripStore: Fetched \(cloudTrips.count) trips from cloud.")
                var mergedTrips = localTrips
                
                for cloudTrip in cloudTrips {
                    if let index = mergedTrips.firstIndex(where: { $0.id == cloudTrip.id }) {
                        print("✅ Merging trip: \(cloudTrip.destination)")
                        
                        // DEEP MERGE: Merge expenses and notes to avoid deletion
                        var existingTrip = mergedTrips[index]
                        
                        // 1. Merge Expenses (ID Union)
                        var mergedExpenses = existingTrip.expenses
                        for cloudExp in cloudTrip.expenses {
                            if let expIndex = mergedExpenses.firstIndex(where: { $0.id == cloudExp.id }) {
                                mergedExpenses[expIndex] = cloudExp
                            } else {
                                mergedExpenses.append(cloudExp)
                            }
                        }
                        existingTrip.expenses = mergedExpenses
                        
                        // 2. Merge Notes (ID Union)
                        var mergedNotes = existingTrip.notes
                        for cloudNote in cloudTrip.notes {
                            if let noteIndex = mergedNotes.firstIndex(where: { $0.id == cloudNote.id }) {
                                mergedNotes[noteIndex] = cloudNote
                            } else {
                                mergedNotes.append(cloudNote)
                            }
                        }
                        existingTrip.notes = mergedNotes
                        
                        // 3. Update top-level fields (destination, dates, budget, etc.)
                        existingTrip.destination = cloudTrip.destination
                        existingTrip.startDate = cloudTrip.startDate
                        existingTrip.endDate = cloudTrip.endDate
                        existingTrip.budgetTotal = cloudTrip.budgetTotal
                        existingTrip.isActive = cloudTrip.isActive
                        existingTrip.isArchived = cloudTrip.isArchived
                        existingTrip.coverImageName = cloudTrip.coverImageName
                        existingTrip.isShared = cloudTrip.isShared
                        existingTrip.coverPhotoURL = cloudTrip.coverPhotoURL
                        // Note: we don't overwrite local coverPhotoData with cloud nulls
                        if let cloudData = cloudTrip.coverPhotoData {
                            existingTrip.coverPhotoData = cloudData
                        }
                        
                        mergedTrips[index] = existingTrip
                    } else {
                        print("➕ Adding new cloud trip: \(cloudTrip.destination)")
                        mergedTrips.append(cloudTrip)
                    }
                }
                
                self.trips = mergedTrips
                print("✅ TripStore: Data merge complete. Total trips: \(self.trips.count)")
            }
        }
    }
    
    /// Call this when user logs in/out to reload their trips
    func reloadForCurrentUser() {
        loadData()
    }
    
    private func loadDummyData() {
        var tokyoConfig = WidgetConfig()
        tokyoConfig.targetCurrency = "JPY"
        tokyoConfig.temperatureUnit = "C"
        
        trips = [
            Trip(destination: "Tokyo, Japan",
                 startDate: Date(),
                 endDate: Date().addingTimeInterval(86400 * 14),
                 budgetTotal: 5000,
                 isActive: true,
                 coverImageName: "airplane",
                 expenses: [
                    Expense(title: "Sushi Dinner", amount: 120, category: "Food", date: Date()),
                    Expense(title: "Subway Pass", amount: 40, category: "Transport", date: Date())
                 ],
                 notes: [
                    TripNote(content: "Visit TeamLabs", type: .wishlist, date: Date())
                 ],
                 widgetConfig: tokyoConfig),
            
            Trip(destination: "Austin, Texas",
                 startDate: Date().addingTimeInterval(86400 * 60),
                 endDate: Date().addingTimeInterval(86400 * 65),
                 budgetTotal: 1200,
                 isActive: false,
                 coverImageName: "car.fill")
        ]
    }
    
    // MARK: - Actions
    
    func addTrip(_ trip: Trip) {
        trips.append(trip)
        
        // Sync to Supabase (fire and forget)
        Task {
            await syncTripToSupabase(trip)
        }
    }
    
    // MARK: - Supabase Sync
    
    @Published var syncStatusMessage: String?
    
    // MARK: - Supabase Sync
    
    private var supabase: SupabaseClient {
        SupabaseManager.client
    }
    
    /// Public method to ensure a trip is synced to Supabase before inviting members
    /// Call this before adding members to avoid foreign key constraint errors
    func ensureTripSynced(tripId: UUID) async -> Error? {
        guard let trip = trips.first(where: { $0.id == tripId }) else {
            print("⚠️ ensureTripSynced: Trip not found locally")
            return NSError(domain: "TripStore", code: 404, userInfo: [NSLocalizedDescriptionKey: "Trip not found locally"])
        }
        return await syncTripToSupabase(trip)
    }
    
    @discardableResult
    private func syncTripToSupabase(_ trip: Trip) async -> Error? {
        guard !AppConfig.offlineMode else { return nil }
        
        // Get current user ID (required for created_by)
        guard let userId = supabase.auth.currentUser?.id else {
            print("❌ Sync failed: No authenticated user")
            return NSError(domain: "TripStore", code: 401, userInfo: [NSLocalizedDescriptionKey: "No authenticated user"])
        }
        
        // Struct for Supabase insert
        struct TripInsert: Codable {
            let id: String
            let name: String // Required by DB
            let created_by: String // Required by DB
            let title: String
            let destination: String
            let start_date: String
            let end_date: String
            let total_budget: Double
            let cover_image_name: String
            let is_active: Bool
            let is_archived: Bool
            let status: String
            let cover_photo_url: String?
        }
        
        // Format dates as YYYY-MM-DD for PostgreSQL DATE type
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "yyyy-MM-dd"
        
        let tripData = TripInsert(
            id: trip.id.uuidString,
            name: trip.destination,
            created_by: userId.uuidString,
            title: trip.destination,
            destination: trip.destination,
            start_date: dateFormatter.string(from: trip.startDate),
            end_date: dateFormatter.string(from: trip.endDate),
            total_budget: trip.budgetTotal,
            cover_image_name: trip.coverImageName,
            is_active: trip.isActive,
            is_archived: trip.isArchived,
            status: trip.status,
            cover_photo_url: trip.coverPhotoURL
        )
        
        do {
            // Upsert trip (insert or update)
            try await supabase
                .from("trips")
                .upsert(tripData) // Use upsert to handle updates
                .execute()
            
            print("✅ Trip synced to Supabase: \(trip.destination)")
            
            // Add current user as owner (if not exists)
            // Reuse 'userId' from guard above
            let count: Int = try await supabase
                .from("trip_members")
                .select("trip_id", head: true, count: .exact)
                .eq("trip_id", value: trip.id.uuidString)
                .eq("user_id", value: userId.uuidString)
                .execute()
                .count ?? 0
            
            if count == 0 {
                    struct MemberInsert: Codable {
                        let trip_id: String
                        let user_id: String
                        let role: String
                        let status: String
                        let member_color: String
                    }
                    
                    let memberData = MemberInsert(
                        trip_id: trip.id.uuidString,
                        user_id: userId.uuidString,
                        role: "owner",
                        status: "accepted",
                        member_color: "#FFD700"
                    )
                    
                    try await supabase
                        .from("trip_members")
                        .insert(memberData)
                        .execute()
                    
                    print("✅ Added owner to trip_members")
                } else {
                    print("ℹ️ Membership already exists, skipping owner insert")
                }

        // --- NEW: DEEP SYNC EXPENSES ---
        // Ensure all local expenses for this trip are in the cloud
        print("🔄 Deep Sync: Pushing \(trip.expenses.count) expenses for \(trip.destination)")
        for expense in trip.expenses {
            await syncExpenseToSupabase(expense, tripId: trip.id)
        }

        return nil
    } catch {
        print("❌ Failed to sync trip to Supabase: \(error)")
        return error
    }
}
    
    func updateTrip(_ trip: Trip) {
        if let index = trips.firstIndex(where: { $0.id == trip.id }) {
            trips[index] = trip
            updateAndSync(trip.id)
        }
    }
    
    // MARK: - Safe Update Wrapper
    private func updateAndSync(_ tripId: UUID) {
        if let trip = trips.first(where: { $0.id == tripId }) {
            Task { await syncTripToSupabase(trip) }
        }
    }
    
    func addExpense(to trip: Trip, expense: Expense) {
        if let index = trips.firstIndex(where: { $0.id == trip.id }) {
            var newExpense = expense
            // Auto-assign current user if missing
            if newExpense.userId == nil {
                newExpense.userId = supabase.auth.currentUser?.id
            }
            
            trips[index].expenses.append(newExpense)
            updateAndSync(trip.id)
            
            // Sync specific expense row
            Task { await syncExpenseToSupabase(newExpense, tripId: trip.id) }
        }
    }
    
    private func syncExpenseToSupabase(_ expense: Expense, tripId: UUID) async {
        guard !AppConfig.offlineMode else { return }
        
        struct ExpenseInsert: Codable {
            let id: UUID
            let trip_id: UUID
            let paid_by: UUID? // Aligned with DB column
            let title: String
            let amount: Double
            let category: String
            let user_name: String?
            let date: Date
        }
        
        let data = ExpenseInsert(
            id: expense.id,
            trip_id: tripId,
            paid_by: expense.userId,
            title: expense.title,
            amount: expense.amount,
            category: expense.category,
            user_name: expense.userName,
            date: expense.date
        )
        
        do {
            try await supabase.from("expenses").upsert(data).execute()
            print("✅ Expense synced: \(expense.title)")
        } catch {
            print("❌ Failed to sync expense: \(error)")
        }
    }
    
    func addNote(to trip: Trip, note: TripNote) {
        if let index = trips.firstIndex(where: { $0.id == trip.id }) {
            trips[index].notes.append(note)
            updateAndSync(trip.id)
        }
    }
    
    func updateWidgetConfig(for trip: Trip, config: WidgetConfig) {
        if let index = trips.firstIndex(where: { $0.id == trip.id }) {
            trips[index].widgetConfig = config
            updateAndSync(trip.id)
        }
    }
    
    func setTripActive(_ trip: Trip, active: Bool) {
        if let index = trips.firstIndex(where: { $0.id == trip.id }) {
            if active {
                // ONE-ACTIVE RULE: Deactivate all other trips
                for i in trips.indices {
                    if trips[i].id != trip.id && trips[i].isActive {
                        trips[i].isActive = false
                        trips[i].status = "upcoming"
                        updateAndSync(trips[i].id)
                    }
                }
                trips[index].isActive = true
                trips[index].status = "active"
            } else {
                trips[index].isActive = false
                trips[index].status = "upcoming"
            }
            updateAndSync(trip.id)
        }
    }
    
    func archiveTrip(_ trip: Trip) {
        if let index = trips.firstIndex(where: { $0.id == trip.id }) {
            trips[index].isActive = false
            trips[index].isArchived = true
            trips[index].status = "archived"
            updateAndSync(trip.id)
        }
    }
    
    func unarchiveTrip(_ trip: Trip) {
        if let index = trips.firstIndex(where: { $0.id == trip.id }) {
            trips[index].isArchived = false
            trips[index].status = "upcoming"
            updateAndSync(trip.id)
        }
    }
    
    // Sync All (Recovery)
    func syncAllTrips() async {
        await MainActor.run { syncStatusMessage = "Syncing \(trips.count) trips..." }
        print("🔄 Syncing all \(trips.count) trips to cloud...")
        
        var successCount = 0
        for trip in trips {
            await syncTripToSupabase(trip)
            successCount += 1
        }
        print("✅ Sync All Complete")
        await MainActor.run { syncStatusMessage = "✅ Synced \(successCount) trips!" }
        
        // Clear message after delay
        try? await Task.sleep(nanoseconds: 3 * 1_000_000_000)
        await MainActor.run { syncStatusMessage = nil }
    }
    
    func nukeAndReload() {
        try? FileManager.default.removeItem(at: fileURL)
        loadDummyData()
    }
    
    // Clear in-memory trips (for logout)
    func clear() {
        trips = []
    }
}
