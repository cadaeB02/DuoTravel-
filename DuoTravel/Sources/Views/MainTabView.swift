import SwiftUI

struct MainTabView: View {
    @ObservedObject var store: TripStore
    @EnvironmentObject var theme: ThemeManager
    var onSelectTrip: (Trip) -> Void
    
    @State private var selectedTab: Int = 0
    
    // Track which sheet to show
    // Track system
    @State private var isCommanderExpanded = false
    @State private var activeSheet: ActiveSheet?
    
    enum ActiveSheet: Identifiable {
        case planTrip
        case quickExpense
        case quickNote
        
        var id: Int { hashValue }
    }
    
    var body: some View {
        ZStack(alignment: .bottom) {
            // 1. CONTENT LAYER
            TabView(selection: $selectedTab) {
                TripListView(store: store, onSelectTrip: onSelectTrip)
                    .tag(0)
                
                GlobalHubView(store: store)
                    .tag(1)
                
                // Ghost Tab for spacing
                Color.clear
                    .tag(2)
                
                DuoTabView(store: store)
                    .tag(3)
                
                ProfileView(store: store)
                    .tag(4)
            }
            .preferredColorScheme(.dark)
            // Hide Native Tab Bar
            .onAppear {
                UITabBar.appearance().isHidden = true
            }
            
            // 2. THE SUPER COMMANDER OVERLAY (Expanded State)
            if isCommanderExpanded {
                // Dimmed Background
                Color.black.opacity(0.4)
                    .ignoresSafeArea()
                    .onTapGesture {
                        withAnimation(.spring()) {
                            isCommanderExpanded = false
                        }
                    }
                
                // The "Jump Up" Action Row
                HStack(spacing: 20) {
                    // Action 1: Expense
                    Button(action: {
                        withAnimation { isCommanderExpanded = false }
                        activeSheet = .quickExpense
                    }) {
                        VStack(spacing: 8) {
                            Circle()
                                .fill(.ultraThinMaterial)
                                .frame(width: 60, height: 60)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 30)
                                        .stroke(theme.getAccentColor().opacity(0.5), lineWidth: 1)
                                )
                                .overlay(Image(systemName: "banknote").font(.title2).foregroundColor(theme.getAccentColor()))
                            
                            Text("Expense")
                                .font(.caption).bold()
                                .foregroundColor(.white)
                        }
                    }
                    
                    // Action 2: Note
                    Button(action: {
                        withAnimation { isCommanderExpanded = false }
                        activeSheet = .quickNote
                    }) {
                        VStack(spacing: 8) {
                            Circle()
                                .fill(.ultraThinMaterial)
                                .frame(width: 60, height: 60)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 30)
                                        .stroke(theme.getAccentColor().opacity(0.5), lineWidth: 1)
                                )
                                .overlay(Image(systemName: "note.text").font(.title2).foregroundColor(theme.getAccentColor()))
                            
                            Text("Note")
                                .font(.caption).bold()
                                .foregroundColor(.white)
                        }
                    }
                    
                    // Action 3: Trip
                    Button(action: {
                        withAnimation { isCommanderExpanded = false }
                        activeSheet = .planTrip
                    }) {
                        VStack(spacing: 8) {
                            Circle()
                                .fill(.ultraThinMaterial)
                                .frame(width: 60, height: 60)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 30)
                                        .stroke(theme.getAccentColor().opacity(0.5), lineWidth: 1)
                                )
                                .overlay(Image(systemName: "airplane").font(.title2).foregroundColor(theme.getAccentColor()))
                            
                            Text("Trip")
                                .font(.caption).bold()
                                .foregroundColor(.white)
                        }
                        .neonBlueGlow()
                    }
                }
                .padding(.bottom, 130) // Push up above the bar
                .transition(.move(edge: .bottom).combined(with: .opacity))
                .zIndex(1)
            }

            // 3. CUSTOM SLIDING LIQUID TAB BAR
            if !theme.shouldHideTabBar {
                CustomTabBar(
                    selectedTab: $selectedTab,
                    isCommanderExpanded: $isCommanderExpanded,
                    onJumpUp: {
                        withAnimation(.spring(response: 0.4, dampingFraction: 0.6)) {
                            isCommanderExpanded.toggle()
                        }
                    }
                )
            }
        }
        // 3. HANDLE THE SHEETS
        .sheet(item: $activeSheet) { item in
            switch item {
            case .planTrip:
                PlanTripView(store: store)
                
            case .quickExpense:
                SpeedExpenseView(store: store)
                
            case .quickNote:
                if let activeTrip = store.trips.first(where: { $0.isActive }) ?? store.trips.first(where: { !$0.isArchived }) {
                    AddDataView(trip: activeTrip, defaultToNote: true, onAddExpense: { exp in
                        store.addExpense(to: activeTrip, expense: exp)
                    }, onAddNote: { note in
                        store.addNote(to: activeTrip, note: note)
                    })
                } else {
                    PlanTripView(store: store)
                }
            }
        }
    }
}

// -----------------------------------------------------------------------------
// MARK: - Custom Tab Bar Components
// -----------------------------------------------------------------------------

struct CustomTabBar: View {
    @Binding var selectedTab: Int
    @Binding var isCommanderExpanded: Bool
    @EnvironmentObject var theme: ThemeManager
    
    var onJumpUp: () -> Void
    
    // DRAG STATE
    @State private var dragOffset: CGFloat = 0
    @State private var isDragging: Bool = false
    
    // TAB CONFIG
    let tabCount = 5
    
    var body: some View {
        GeometryReader { geo in
            let totalWidth = geo.size.width - 32 // Horizontal padding 16*2
            let itemWidth = totalWidth / CGFloat(tabCount)
            let pillWidth: CGFloat = itemWidth - 8 // Inset pill slightly
            
            ZStack(alignment: .leading) {
                // 1. The Glass Dock Background (Track)
                PremiumLiquidGlass(cornerRadius: 40)
                    .frame(height: 80)
                
                // 2. The Sliding Liquid Glass Pill (Selection)
                // Position: (Index * ItemWidth) + Padding + Center Offset + Drag
                PremiumLiquidGlass(cornerRadius: 36)
                    .frame(width: pillWidth, height: 72)
                    .offset(x: 4) // Initial inset padding
                    .offset(x: (CGFloat(selectedTab) * itemWidth))
                    .offset(x: isDragging ? dragOffset : 0)
                    .animation(.interactiveSpring(response: 0.3, dampingFraction: 0.7), value: selectedTab)
                    .animation(.interactiveSpring(response: 0.3, dampingFraction: 0.7), value: dragOffset)
                
                // 3. The Tab Icons
                HStack(spacing: 0) {
                    ForEach(0..<tabCount, id: \.self) { index in
                        Button(action: {
                            // Tap to switch
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                                selectedTab = index
                                isDragging = false
                                dragOffset = 0
                            }
                            if index == 2 { onJumpUp() }
                        }) {
                            VStack(spacing: 4) {
                                if index == 2 {
                                    // Commander Icon
                                    Image(systemName: "plus")
                                        .font(.title2).bold()
                                        .foregroundColor(.white)
                                        .rotationEffect(.degrees(isCommanderExpanded ? 45 : 0))
                                } else {
                                    // Standard Icons
                                    let iconName = getIcon(for: index)
                                    let title = getTitle(for: index)
                                    
                                    Image(systemName: iconName)
                                        .font(.title2)
                                        .foregroundColor(selectedTab == index ? .white : .gray.opacity(0.6))
                                        .scaleEffect(selectedTab == index ? 1.1 : 1.0)
                                    
                                    Text(title)
                                        .font(.caption2)
                                        .foregroundColor(selectedTab == index ? .white : .gray.opacity(0.6))
                                }
                            }
                            .frame(width: itemWidth, height: 80)
                            .contentShape(Rectangle())
                        }
                    }
                }
            }
            .padding(.horizontal, 16)
            // GESTURE ON THE CONTAINER (Like a Slider/Segmented Control)
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        isDragging = true
                        
                        // Calculate the "ideal" index based on touch location
                        // Location relative to the ZStack (0...totalWidth)
                        let locationX = value.location.x
                        
                        // Prevent dragging purely by offset accumulation, map position directly
                        // But to keep smooth animation from current tab, we can use offset relative to current tab
                        // OR just map location directly to pill position?
                        // Let's map location directly to temporary offset for visual feedback
                        
                        // Calculate offset from the *current* tab's center
                        let currentTabX = (CGFloat(selectedTab) * itemWidth) + (itemWidth/2)
                        let delta = locationX - currentTabX
                        dragOffset = delta
                    }
                    .onEnded { value in
                        isDragging = false
                        
                        // Calculate final index based on touch location
                        let locationX = value.location.x
                        let index = Int((locationX / itemWidth).rounded(.down))
                        
                        // Clamp
                        let clampedIndex = min(max(index, 0), tabCount - 1)
                        
                        // Snap
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.75)) {
                            selectedTab = clampedIndex
                            dragOffset = 0
                        }
                        
                        if clampedIndex == 2 {
                            onJumpUp()
                        }
                    }
            )
        }
        .frame(height: 80)
        .overlay(
            // The Fixed Red Commander Button (Center)
            Button(action: onJumpUp) {
                ZStack {
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [theme.getAccentColor(), theme.getAccentColor().opacity(0.8)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        .frame(width: 56, height: 56)
                        .shadow(color: theme.getAccentColor().opacity(0.4), radius: 8, x: 0, y: 4)
                    
                    Image(systemName: "plus")
                        .font(.title2).bold()
                        .foregroundColor(.white)
                        .rotationEffect(.degrees(isCommanderExpanded ? 45 : 0))
                }
            }
            .offset(y: -10)
            // Hide if selectedTab == 2 (The pill covers it/acts as background)
            // Or keep visually on top? User said "normal but still leave interaction"
            // Let's hide it when selected to let the Glass Pill be the glowing background
             .opacity(selectedTab == 2 ? 0 : 1)
            , alignment: .bottom
        )
        .padding(.bottom, 10)
    }
    
    // Helpers
    func getIcon(for index: Int) -> String {
        switch index {
        case 0: return "map.fill"
        case 1: return "wallet.pass.fill"
        case 2: return "plus"
        case 3: return "message.fill"
        case 4: return "person.circle.fill"
        default: return ""
        }
    }
    
    func getTitle(for index: Int) -> String {
        switch index {
        case 0: return "Trips"
        case 1: return "Wallet"
        case 2: return ""
        case 3: return "Duo"
        case 4: return "Profile"
        default: return ""
        }
    }
}



