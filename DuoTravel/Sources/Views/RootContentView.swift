import SwiftUI

struct RootContentView: View {
    @EnvironmentObject var auth: AuthManager
    
    @StateObject var theme = ThemeManager()
    @StateObject var store = TripStore()
    @StateObject var chatService = ChatService()
    
    @State var selectedTrip: Trip? 
    @State var showDebugMenu: Bool = false
    
    var body: some View {
        ZStack {
            if auth.isLoading {
                // Splash / Loading State
                VStack {
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle(tint: .blue))
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color.black)
            } else {
                Group {
                    if auth.session == nil {
                        // STATE 1: ONBOARDING / AUTH
                        OnboardingView(showDevMenu: { showDebugMenu = true })
                    } else {
                        // STATE 2: THE MAIN APP
                        ZStack {
                            if let trip = selectedTrip {
                                DashboardView(store: store, trip: trip, onBack: {
                                    withAnimation {
                                        selectedTrip = nil
                                    }
                                })
                                .transition(.move(edge: .trailing))
                            } else {
                                MainTabView(store: store, onSelectTrip: { trip in
                                    withAnimation {
                                        selectedTrip = trip
                                    }
                                })
                            }
                        }
                    }
                }
                .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.8), value: auth.session == nil)
        .animation(.easeInOut(duration: 0.8), value: auth.isLoading)
        .onAppear {
            // ONLY Auto-launch trip if we have a session
            if auth.session != nil {
                store.reloadForCurrentUser() // Load correct user's trips
                if let active = store.trips.first(where: { $0.isActive }) {
                    selectedTrip = active
                }
            }
        }
        .onChange(of: auth.session) { _, newValue in
            if newValue != nil {
                // User just logged in - reload their trips
                store.reloadForCurrentUser()
                selectedTrip = store.trips.first(where: { $0.isActive })
            } else {
                // User logged out - clear selection and data
                selectedTrip = nil
                store.clear()
            }
        }
        .environmentObject(theme)
        .environmentObject(chatService)
        .tint(theme.getAccentColor())
        
        // Global Dev Trigger
        .onTapGesture(count: 3) {
            showDebugMenu = true
        }
        .sheet(isPresented: $showDebugMenu) {
            DebugView(store: store)
                .environmentObject(theme)
        }
    }
}
