import SwiftUI

@main
struct DuoTravelApp: App {
    @StateObject private var tripStore = TripStore()
    @StateObject private var authManager = AuthManager()
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(tripStore)
                .environmentObject(authManager)
        }
    }
}
