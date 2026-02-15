import SwiftUI
import Supabase
import PhotosUI

struct DebugView: View {
    @EnvironmentObject var theme: ThemeManager
    @EnvironmentObject var auth: AuthManager
    @ObservedObject var store: TripStore
    @Environment(\.dismiss) var dismiss
    
    // Feedback Persistence
    @AppStorage("debug_feedback_notes") private var feedbackNotes: String = ""
    @State private var selectedItems: [PhotosPickerItem] = []
    @State private var selectedImages: [Image] = []
    @State private var isExportingImages = false
    
    @State private var showClearTripsAlert = false
    @State private var showClearProfilesAlert = false
    
    var body: some View {
        NavigationView {
            Form {
                // SECTION 1: ELI'S COLOR LAB
                Section(header: Text("🎨 Eli's Color Lab")) {
                    Picker("Main Accent Color", selection: $theme.accentColorName) {
                        Text("Default Blue").tag("Blue")
                        Text("Money Green").tag("Green")
                        Text("Sunset Orange").tag("Orange")
                        Text("Hot Pink").tag("Pink")
                        Text("Royal Purple").tag("Purple")
                        Text("Fire Red").tag("Red")
                    }
                    
                    Picker("Glass Tint", selection: $theme.glassTintName) {
                        Text("Frosty White").tag("White")
                        Text("Dark Mode Black").tag("Black")
                        Text("Minty").tag("Green")
                        Text("Rose").tag("Pink")
                        Text("Ocean").tag("Blue")
                        Text("Sunset").tag("Orange")
                    }
                    
                    HStack {
                        Text("Glass Intensity")
                        Slider(value: $theme.glassOpacity, in: 0.0...0.5)
                    }
                    
                    // Preview Box
                    HStack {
                        Text("Preview")
                        Spacer()
                        RoundedRectangle(cornerRadius: 12)
                            .fill(.ultraThinMaterial)
                            .overlay(
                                RoundedRectangle(cornerRadius: 12)
                                    .fill(theme.getGlassColor())
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 12)
                                    .stroke(theme.getAccentColor().opacity(0.5), lineWidth: 2)
                            )
                            .frame(width: 80, height: 50)
                    }
                }
                
                // SECTION: FEEDBACK & BUGS (NEW)
                Section(header: Text("📝 Feedback & Bugs")) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Log bugs or feature requests here. This text is saved automatically.")
                            .font(.caption)
                            .foregroundColor(.gray)
                        
                        TextEditor(text: $feedbackNotes)
                            .frame(height: 150)
                            .padding(4)
                            .background(Color.white.opacity(0.05))
                            .cornerRadius(8)
                            .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.white.opacity(0.1), lineWidth: 1))
                    }
                    .padding(.vertical, 4)
                    
                    PhotosPicker(selection: $selectedItems,
                                 maxSelectionCount: 5,
                                 matching: .images) {
                        HStack {
                            Image(systemName: "photo.on.rectangle.angled")
                            Text("Attach Screenshots (\(selectedImages.count)/5)")
                            Spacer()
                            if isExportingImages {
                                ProgressView()
                            }
                        }
                    }
                    .onChange(of: selectedItems) { _, _ in
                        loadSelectedImages()
                    }
                    
                    if !selectedImages.isEmpty {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 10) {
                                ForEach(0..<selectedImages.count, id: \.self) { index in
                                    ZStack(alignment: .topTrailing) {
                                        selectedImages[index]
                                            .resizable()
                                            .scaledToFill()
                                            .frame(width: 80, height: 80)
                                            .cornerRadius(8)
                                            .clipped()
                                        
                                        Button(action: {
                                            selectedItems.remove(at: index)
                                            selectedImages.remove(at: index)
                                        }) {
                                            Image(systemName: "xmark.circle.fill")
                                                .foregroundColor(.white)
                                                .background(Color.black.opacity(0.6).clipShape(Circle()))
                                        }
                                        .padding(4)
                                    }
                                }
                            }
                            .padding(.vertical, 8)
                        }
                    }
                }
                
                // SECTION 2: DATA CONTROL
                Section(header: Text("🛠 Data Tools")) {
                    // DEV SKIP (God Mode)
                    Button(action: devSkip) {
                        HStack {
                            Image(systemName: "bolt.fill")
                            Text("Dev Skip (Setup Dev Profile)")
                        }
                        .foregroundColor(.green)
                    }
                    
                    Button(action: {
                        store.trips.removeAll()
                        Task { await auth.signOut() }
                    }) {
                        HStack {
                            Image(systemName: "trash.fill")
                            Text("Nuke All & Reset Onboarding")
                        }
                        .foregroundColor(.red)
                    }
                    
                    Button(action: {
                        store.nukeAndReload()
                    }) {
                        HStack {
                            Image(systemName: "sparkles")
                            Text("Reset to Demo Data")
                        }
                        .foregroundColor(.blue)
                    }
                    
                    Button(action: {
                        theme.accentColorName = "Blue"
                        theme.glassTintName = "White"
                        theme.glassOpacity = 0.0
                    }) {
                        HStack {
                            Image(systemName: "arrow.counterclockwise")
                            Text("Reset Theme to Default")
                        }
                        .foregroundColor(.orange)
                    }
                }
                
                // SECTION: ACCOUNT / USER SWITCHING
                Section(header: Text("👤 Account")) {
                    Button(action: {
                        Task { await auth.signOut() }
                    }) {
                        HStack {
                            Image(systemName: "rectangle.portrait.and.arrow.right")
                            Text("Sign Out (Switch User)")
                        }
                        .foregroundColor(.red)
                    }
                }
                
                // SECTION: SUPABASE DATA MANAGEMENT
                Section(header: Text("☁️ Supabase Data")) {
                    Button(action: {
                        Task { await store.syncAllTrips() }
                    }) {
                        HStack {
                            Image(systemName: "arrow.triangle.2.circlepath")
                            Text("Sync All Local Trips to Cloud")
                        }
                        .foregroundColor(.blue)
                    }
                    
                    Button(action: { showClearTripsAlert = true }) {
                        HStack {
                            Image(systemName: "airplane.circle.fill")
                            Text("Clear All Trips (Supabase)")
                        }
                        .foregroundColor(.orange)
                    }
                    
                    Button(action: { showClearProfilesAlert = true }) {
                        HStack {
                            Image(systemName: "person.crop.circle.badge.xmark")
                            Text("Clear All Profiles (Supabase)")
                        }
                        .foregroundColor(.orange)
                    }
                }
                
                // SECTION 3: APP INFO
                Section(header: Text("ℹ️ App Info")) {
                    HStack {
                        Text("Version")
                        Spacer()
                        Text("1.0 (Alpha)")
                            .foregroundColor(.gray)
                    }
                    HStack {
                        Text("Onboarded")
                        Spacer()
                        Text(UserDefaults.standard.bool(forKey: "hasOnboarded") ? "Yes" : "No")
                            .foregroundColor(.gray)
                    }
                    HStack {
                        Text("User Email")
                        Spacer()
                        Text(auth.session?.user.email ?? "Not Set")
                            .foregroundColor(.gray)
                    }
                    HStack {
                        Text("Trips Stored")
                        Spacer()
                        Text("\(store.trips.count)")
                            .foregroundColor(.gray)
                    }
                    HStack {
                        Text("Total Expenses")
                        Spacer()
                        Text("\(store.trips.reduce(0) { $0 + $1.expenses.count })")
                            .foregroundColor(.gray)
                    }
                }
            }
            .navigationTitle("Dev Menu 🕵️‍♂️")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
        .alert("Clear All Trips?", isPresented: $showClearTripsAlert) {
            Button("Cancel", role: .cancel) { }
            Button("Delete All", role: .destructive) {
                clearSupabaseTrips()
            }
        } message: {
            Text("This will permanently delete all trips from Supabase and your device. This cannot be undone.")
        }
        .alert("Clear All Profiles?", isPresented: $showClearProfilesAlert) {
            Button("Cancel", role: .cancel) { }
            Button("Delete All", role: .destructive) {
                clearSupabaseProfiles()
            }
        } message: {
            Text("This will delete all user profiles and friends from Supabase. You may need to re-create your account.")
        }
    }
    
    private func loadSelectedImages() {
        Task {
            isExportingImages = true
            selectedImages.removeAll()
            
            for item in selectedItems {
                if let data = try? await item.loadTransferable(type: Data.self) {
                    if let uiImage = UIImage(data: data) {
                        let image = Image(uiImage: uiImage)
                        selectedImages.append(image)
                    }
                }
            }
            isExportingImages = false
        }
    }
    
    private func devSkip() {
        // 1. Set Onboarding as Done
        UserDefaults.standard.set(true, forKey: "hasOnboarded")
        // 2. Set Dev Name
        UserDefaults.standard.set("Dev User 01", forKey: "userName")
        // 3. Inject Dummy Trips
        store.trips = [
            Trip(destination: "Tokyo, Japan",
                 startDate: Date(),
                 endDate: Date().addingTimeInterval(86400 * 14),
                 budgetTotal: 5000,
                 isActive: true,
                 coverImageName: "airplane",
                 expenses: [
                    Expense(title: "Dev Sushi", amount: 50, category: "Food", date: Date()),
                    Expense(title: "JR Pass", amount: 200, category: "Transport", date: Date())
                 ],
                 notes: [
                    TripNote(content: "Dev test note", type: .logistic, date: Date())
                 ]),
            Trip(destination: "Bali, Indonesia",
                 startDate: Date().addingTimeInterval(86400 * 60),
                 endDate: Date().addingTimeInterval(86400 * 65),
                 budgetTotal: 1200,
                 isActive: false,
                 coverImageName: "leaf.fill")
        ]
        // 4. Close Menu
        dismiss()
    }
    
    private func signOut() {
        Task {
            await auth.signOut()
            await MainActor.run {
                dismiss()
            }
        }
    }
    
    private func clearSupabaseTrips() {
        let supabase = SupabaseManager.client
        
        Task {
            do {
                // Clear trip_members first (due to foreign key)
                try await supabase.from("trip_members").delete().neq("trip_id", value: "00000000-0000-0000-0000-000000000000").execute()
                // Clear trips
                try await supabase.from("trips").delete().neq("id", value: "00000000-0000-0000-0000-000000000000").execute()
                print("✅ Cleared all trips from Supabase")
                
                // Also clear local trips
                await MainActor.run {
                    store.trips.removeAll()
                }
            } catch {
                print("❌ Failed to clear trips: \(error)")
            }
        }
    }
    
    private func clearSupabaseProfiles() {
        let supabase = SupabaseManager.client
        
        Task {
            do {
                // Clear friends first
                try await supabase.from("friends").delete().neq("id", value: "00000000-0000-0000-0000-000000000000").execute()
                // Clear profiles
                try await supabase.from("profiles").delete().neq("id", value: "00000000-0000-0000-0000-000000000000").execute()
                print("✅ Cleared all profiles from Supabase")
            } catch {
                print("❌ Failed to clear profiles: \(error)")
            }
        }
    }
}
