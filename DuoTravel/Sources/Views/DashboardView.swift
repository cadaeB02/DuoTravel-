import SwiftUI
import PhotosUI

struct DashboardView: View {
    @ObservedObject var store: TripStore
    @EnvironmentObject var theme: ThemeManager
    var trip: Trip
    let onBack: () -> Void
    
    @State private var showDeactivateMenu = false
    @State private var showQuickAdd = false
    @State private var showWidgetEditor = false
    @State private var showShareSheet = false
    @State private var showAddMember = false
    @State private var showChat = false
    @State private var showActivationAlert = false
    @State private var showPlanningMenu = false
    @StateObject private var friendService = FriendService()
    @StateObject private var packingService = PackingService()
    @StateObject private var tripService = TripService()
    @EnvironmentObject var chatService: ChatService
    
    @State private var selectedHeaderItem: PhotosPickerItem? = nil
    @State private var isUploadingHeader = false
    
    // Find the current trip from store (for live updates)
    var currentTrip: Trip {
        store.trips.first(where: { $0.id == trip.id }) ?? trip
    }
    
    var body: some View {
        ZStack {
            Color.black.edgesIgnoringSafeArea(.all)
            
            ScrollView {
                VStack(spacing: 16) {
                    
                    // --- HEADER ---
                    HStack {
                        GlassBackButton(action: onBack)
                        Spacer()
                        
                        if currentTrip.isActive {
                            Button(action: { showDeactivateMenu = true }) {
                                HStack(spacing: 6) {
                                    Circle()
                                        .fill(Color.green)
                                        .frame(width: 8, height: 8)
                                    Text("ACTIVE")
                                        .font(.caption).bold()
                                }
                                .padding(.horizontal, 12)
                                .padding(.vertical, 8)
                                .background(Color.green.opacity(0.2))
                                .foregroundColor(.green)
                                .cornerRadius(12)
                            }
                            .buttonStyle(TouchFeedback())
                            
                            // NEW: Chat Button
                            Button(action: { showChat = true }) {
                                Image(systemName: "bubble.left.and.bubble.right.fill")
                                    .font(.system(size: 16, weight: .bold))
                                    .foregroundColor(.white)
                                    .padding(12) // Slightly increased padding
                                    .background(.ultraThinMaterial)
                                    .clipShape(Circle())
                                    .overlay(Circle().stroke(Color.white.opacity(0.1), lineWidth: 1))
                                    .contentShape(Circle()) // Better hit area
                            }
                            .buttonStyle(TouchFeedback())
                            .padding(.leading, 4)
                        } else {
                            Button(action: { showPlanningMenu = true }) {
                                Text("PLANNING")
                                    .font(.caption).bold()
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 8)
                                    .background(Color.gray.opacity(0.3))
                                    .foregroundColor(.gray)
                                    .cornerRadius(12)
                            }
                            .buttonStyle(TouchFeedback())
                        }
                    }
                    .padding(.top, 50)
                    
                    // --- HERO CARD ---
                    ZStack {
                        // 1. Base Glass background
                        RoundedRectangle(cornerRadius: 24)
                            .fill(.ultraThinMaterial)
                            .overlay(RoundedRectangle(cornerRadius: 24).fill(theme.getGlassColor()))
                            .overlay(RoundedRectangle(cornerRadius: 24).stroke(theme.getAccentColor().opacity(0.3), lineWidth: 1))
                        
                        // 2. Full Bleed Gradient
                        MeshGradientView(color1: .blue.opacity(0.3), color2: .purple.opacity(0.3))
                            .opacity(0.5)
                            .clipShape(RoundedRectangle(cornerRadius: 24))
                        
                        // 3. Content (Padded)
                        VStack(alignment: .leading) {
                            HStack {
                                Text(currentTrip.isActive ? "CURRENT LOCATION" : "UPCOMING TRIP")
                                    .font(.caption).bold().foregroundColor(.white.opacity(0.6))
                                Spacer()
                                PhotosPicker(selection: $selectedHeaderItem, matching: .images) {
                                    Image(systemName: "camera.fill")
                                        .foregroundColor(.white.opacity(0.6))
                                        .font(.subheadline)
                                        .padding(8)
                                        .background(.ultraThinMaterial)
                                        .clipShape(Circle())
                                }
                            }
                            Spacer()
                            Text(currentTrip.destination)
                                    .font(.largeTitle).bold().foregroundColor(.white)
                                    .shadow(color: .black.opacity(0.3), radius: 5)
                            
                            if currentTrip.isActive {
                                HStack {
                                    Text("$\(Int(currentTrip.budgetSpent))")
                                        .foregroundColor(.white)
                                    Text("/ $\(Int(currentTrip.budgetTotal))")
                                        .foregroundColor(.white.opacity(0.4))
                                }
                                .font(.title3).bold()
                                
                                // Budget Progress Bar
                                GeometryReader { geo in
                                    ZStack(alignment: .leading) {
                                        RoundedRectangle(cornerRadius: 4)
                                            .fill(Color.white.opacity(0.1))
                                            .frame(height: 6)
                                        
                                        let color = currentTrip.budgetRemaining > 0 ? Color.green : Color.red
                                        RoundedRectangle(cornerRadius: 4)
                                            .fill(color)
                                            .frame(width: min(geo.size.width * CGFloat(currentTrip.budgetSpent / max(currentTrip.budgetTotal, 1)), geo.size.width), height: 6)
                                            .shadow(color: color.opacity(0.5), radius: 4) // Subtle glow
                                    }
                                }
                                .frame(height: 6)
                            } else {
                                Text(currentTrip.dateString)
                                    .font(.title3).bold().foregroundColor(.blue)
                            }
                        }
                        .padding()
                        .background {
                            if let data = currentTrip.coverPhotoData, let uiImage = UIImage(data: data) {
                                Image(uiImage: uiImage)
                                    .resizable()
                                    .scaledToFill()
                                    .overlay(Color.black.opacity(0.3))
                            } else {
                                MeshGradientView(color1: theme.getAccentColor(), color2: .black)
                                    .overlay(Color.black.opacity(0.2))
                            }
                        }
                        .clipShape(RoundedRectangle(cornerRadius: 24))
                        .overlay(RoundedRectangle(cornerRadius: 24).stroke(Color.white.opacity(0.1), lineWidth: 1))
                    }
                    .frame(height: 200)
                    
                    // --- ACTION BUTTON ---
                    if !currentTrip.isActive {
                        Button(action: {
                            if store.trips.contains(where: { $0.isActive }) {
                                showActivationAlert = true
                            } else {
                                store.setTripActive(trip, active: true)
                            }
                        }) {
                            HStack {
                                Image(systemName: "location.fill")
                                Text("I'm Here! Start Trip")
                            }
                            .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(GlassButtonStyle(color: .blue))
                    } else {
                        // Prominent Add Expense Button
                        Button(action: { showQuickAdd = true }) {
                            HStack(spacing: 16) {
                                ZStack {
                                    Circle()
                                        .fill(theme.getAccentColor())
                                        .frame(width: 48, height: 48)
                                    Image(systemName: "plus")
                                        .font(.title2).bold()
                                        .foregroundColor(.black)
                                }
                                
                                VStack(alignment: .leading, spacing: 4) {
                                    Text("Add Expense")
                                        .font(.title3).bold()
                                        .foregroundColor(.white)
                                    Text("Log a new cost for this trip")
                                        .font(.caption)
                                        .foregroundColor(.white.opacity(0.6))
                                }
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .foregroundColor(.white.opacity(0.3))
                            }
                            .padding()
                            .frame(maxWidth: .infinity)
                            .background(PremiumLiquidGlass(cornerRadius: 24))
                            .shadow(color: theme.getAccentColor().opacity(0.3), radius: 15)
                        }
                        .buttonStyle(TouchFeedback())
                        .padding(.horizontal)
                    }
                    
                    // --- QUICK ADD (Bento Style) ---
                    if !currentTrip.isArchived {
                        Button(action: { showQuickAdd = true }) {
                            HStack(spacing: 16) {
                                Circle()
                                    .fill(theme.getAccentColor().opacity(0.1))
                                    .frame(width: 50, height: 50)
                                    .overlay(
                                        Image(systemName: "plus")
                                            .font(.title3).bold()
                                            .foregroundColor(theme.getAccentColor())
                                    )
                                
                                VStack(alignment: .leading, spacing: 4) {
                                    Text("Quick Add")
                                        .font(.headline)
                                        .foregroundColor(.white)
                                    Text("Log expense or note")
                                        .font(.caption)
                                        .foregroundColor(.white.opacity(0.6))
                                }
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .foregroundColor(.white.opacity(0.3))
                            }
                            .padding()
                            .background(PremiumLiquidGlass(cornerRadius: 24))
                        }
                        .buttonStyle(TouchFeedback())
                    }
                    
                    // --- FIELD GUIDE (NOTES) ---
                    if !currentTrip.notes.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Field Guide")
                                .font(.headline)
                                .foregroundColor(.gray)
                            
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 12) {
                                    ForEach(currentTrip.notes) { note in
                                        ZStack {
                                            RoundedRectangle(cornerRadius: 16)
                                                .fill(.ultraThinMaterial)
                                                .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.white.opacity(0.1), lineWidth: 1))
                                            
                                            VStack(alignment: .leading, spacing: 8) {
                                                Text(note.type.rawValue.uppercased())
                                                    .font(.caption2).bold()
                                                    .foregroundColor(.blue)
                                                
                                                Text(note.content)
                                                    .font(.caption).bold()
                                                    .foregroundColor(.white)
                                                    .lineLimit(3)
                                            }
                                            .padding(12)
                                        }
                                        .frame(width: 140, height: 100)
                                    }
                                }
                            }
                        }
                    }
                    
                    // --- RECENT EXPENSES ---
                    if !currentTrip.expenses.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Recent Expenses")
                                .font(.headline)
                                .foregroundColor(.gray)
                            
                            ForEach(currentTrip.expenses.suffix(5).reversed()) { expense in
                                HStack(spacing: 12) {
                                    // User Avatar / Initial
                                    Circle()
                                        .fill(theme.getAccentColor().opacity(0.1))
                                        .frame(width: 32, height: 32)
                                        .overlay(
                                            Text(String(expense.userName?.prefix(1) ?? "?").uppercased())
                                                .font(.caption).bold()
                                                .foregroundColor(theme.getAccentColor())
                                        )
                                    
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(expense.title)
                                            .font(.subheadline).bold()
                                            .foregroundColor(.white)
                                        Text(expense.category)
                                            .font(.system(size: 10))
                                            .foregroundColor(.gray)
                                    }
                                    
                                    Spacer()
                                    
                                    VStack(alignment: .trailing, spacing: 2) {
                                        Text("-$\(Int(expense.amount))")
                                            .font(.subheadline).bold()
                                            .foregroundColor(.red.opacity(0.8))
                                        if let name = expense.userName {
                                            Text(name)
                                                .font(.system(size: 10))
                                                .foregroundColor(.gray)
                                        }
                                    }
                                }
                                .padding(.vertical, 8)
                                .padding(.horizontal, 12)
                                .background(Color.white.opacity(0.05))
                                .cornerRadius(12)
                            }
                        }
                    }

                    // --- DYNAMIC WIDGET GRID ---
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text("Dashboard")
                                .font(.headline).foregroundColor(.gray)
                            Spacer()
                            Button(action: { showWidgetEditor = true }) {
                                Text("Edit")
                                    .font(.caption).bold()
                                    .foregroundColor(theme.getAccentColor())
                                    .padding(8) // Increased hit area
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(TouchFeedback())
                        }
                        
                        if currentTrip.widgetConfig.activeWidgets.isEmpty {
                            Button(action: { showWidgetEditor = true }) {
                                GlassBox(height: 110) {
                                    VStack(spacing: 8) {
                                        Image(systemName: "plus.square.dashed")
                                            .font(.largeTitle)
                                            .foregroundColor(theme.getAccentColor())
                                        Text("Add tiles for this trip")
                                            .font(.caption).bold()
                                            .foregroundColor(.white)
                                    }
                                    .frame(maxWidth: .infinity)
                                }
                            }
                            .buttonStyle(TouchFeedback())
                        } else {
                            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 24) {
                                ForEach(currentTrip.widgetConfig.activeWidgets, id: \.self) { widgetType in
                                    renderWidget(type: widgetType)
                                }
                            }
                        }
                    }
                    
                    // --- DUO INVITE / MEMBERSHIP (Unlocked) ---
                    if !currentTrip.isArchived {
                        Button(action: { showAddMember = true }) {
                            GlassBox(height: 60) {
                                HStack {
                                    Image(systemName: "person.2.fill")
                                        .foregroundColor(theme.getAccentColor())
                                    Text("Invite Partner to Trip")
                                        .foregroundColor(.white)
                                    Spacer()
                                    Image(systemName: "plus.circle.fill")
                                        .foregroundColor(theme.getAccentColor())
                                }
                            }
                            .contentShape(Rectangle()) // Entire box is tappable
                        }
                        .buttonStyle(TouchFeedback())
                    }
                    
                    Spacer(minLength: 50)
                }
                .padding()
            }
        }
        // TRIP MANAGEMENT MENU
        .actionSheet(isPresented: Binding(
            get: { showDeactivateMenu || showPlanningMenu },
            set: { if !$0 { showDeactivateMenu = false; showPlanningMenu = false } }
        )) {
            if currentTrip.isActive {
                return ActionSheet(
                    title: Text("Manage Active Trip"),
                    buttons: [
                        .default(Text("Pause Trip"), action: {
                            store.setTripActive(trip, active: false)
                        }),
                        .destructive(Text("Archive Trip"), action: {
                            archiveAndNotify()
                        }),
                        .destructive(Text("Leave Trip"), action: {
                            leaveAndNotify()
                        }),
                        .cancel()
                    ]
                )
            } else {
                return ActionSheet(
                    title: Text("Planning Phase"),
                    message: Text("What would you like to do with this trip?"),
                    buttons: [
                        .destructive(Text("Cancel Trip"), action: {
                            archiveAndNotify()
                        }),
                        .destructive(Text("Leave Trip"), action: {
                            leaveAndNotify()
                        }),
                        .cancel()
                    ]
                )
            }
        }
        // QUICK ADD SHEET
        .sheet(isPresented: $showQuickAdd) {
            AddDataView(trip: currentTrip, defaultToNote: false, onAddExpense: { exp in
                store.addExpense(to: trip, expense: exp)
            }, onAddNote: { note in
                store.addNote(to: trip, note: note)
            })
        }
        // WIDGET EDITOR
        .sheet(isPresented: $showWidgetEditor) {
            WidgetEditSheet(store: store, tripId: trip.id)
        }
        // SHARE SHEET
        .sheet(isPresented: $showShareSheet) {
            ShareSheet(activityItems: ["Join my trip to \(currentTrip.destination) on DuoTravel! Use code: DUO-\(String(currentTrip.id.uuidString.prefix(4)).uppercased())"])
        }
        // ADD MEMBER SHEET
        .sheet(isPresented: $showAddMember) {
            AddTripMemberSheet(tripId: currentTrip.id, store: store, friendService: friendService)
                .environmentObject(theme)
        }
        // CHAT SHEET (Foundation Implemented)
        .fullScreenCover(isPresented: $showChat) {
            ChatView(chatService: chatService, trip: currentTrip)
                .environmentObject(theme)
            }
        .alert("Set Active?", isPresented: $showActivationAlert) {
            Button("Cancel", role: .cancel) { }
            Button("Proceed", role: .destructive) {
                store.setTripActive(trip, active: true)
            }
        } message: {
            Text("This will set your other active trips to upcoming. Proceed?")
        }
        .onAppear {
            Task {
                await friendService.fetchMyProfile()
                await packingService.fetchItems(for: trip.id)
            }
        }
        .onChange(of: selectedHeaderItem) { _, newItem in
            Task {
                if let data = try? await newItem?.loadTransferable(type: Data.self),
                   let uiImage = UIImage(data: data),
                   let compressedData = uiImage.jpegData(compressionQuality: 0.6) {
                    
                    if let index = store.trips.firstIndex(where: { $0.id == trip.id }) {
                        store.trips[index].coverPhotoData = compressedData
                        // In a real app, we'd upload to Supabase storage here too
                        // For now we sync the trip model (which includes the data in vault)
                        store.updateTrip(store.trips[index])
                    }
                }
            }
        }
    }
    
    private func archiveAndNotify() {
        let userName = friendService.currentUserProfile?.username ?? "A user"
        Task {
            await chatService.sendMessage(
                tripId: trip.id,
                content: "\(userName) has archived this trip",
                type: .system
            )
            store.archiveTrip(trip)
            onBack()
        }
    }
    
    private func leaveAndNotify() {
        let userName = friendService.currentUserProfile?.username ?? "A user"
        Task {
            await chatService.sendMessage(
                tripId: trip.id,
                content: "\(userName) has left the chat",
                type: .system
            )
            _ = await tripService.leaveTrip(tripId: trip.id)
            store.trips.removeAll(where: { $0.id == trip.id })
            onBack()
        }
    }

    
    // MARK: - Widget Renderer
    @ViewBuilder
    func renderWidget(type: WidgetType) -> some View {
        // Find index for binding
        if let index = store.trips.firstIndex(where: { $0.id == trip.id }) {
            let configBinding = $store.trips[index].widgetConfig
            
            switch type {
            case .weather:
                WeatherWidget(config: currentTrip.widgetConfig, destination: currentTrip.destination)
                
            case .currency:
                CurrencyWidget(config: configBinding, onSave: { newConfig in
                    store.updateWidgetConfig(for: trip, config: newConfig)
                })
                
            case .time:
                TimeWidget(config: configBinding, onSave: { newConfig in
                    store.updateWidgetConfig(for: trip, config: newConfig)
                })
                
            case .tickets:
                TicketsWidget(trip: currentTrip)
                
            case .packing:
                PackingWidget(config: configBinding, tripId: trip.id, packingService: packingService)
                
            case .photo:
                PhotoWidget(config: configBinding, onSave: { newConfig in
                    store.updateWidgetConfig(for: trip, config: newConfig)
                })
            }
        } else {
            // Fallback if trip not found (shouldn't happen)
            Text("Error")
        }
    }
}

// MARK: - Widget Edit Sheet (Binding wrapper)
struct WidgetEditSheet: View {
    @ObservedObject var store: TripStore
    let tripId: UUID
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        if let index = store.trips.firstIndex(where: { $0.id == tripId }) {
            WidgetEditView(config: $store.trips[index].widgetConfig)
        } else {
            Text("Trip not found")
        }
    }
}
