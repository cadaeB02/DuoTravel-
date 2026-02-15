import SwiftUI
import Supabase

@MainActor
class AuthManager: ObservableObject {
    @Published var session: Session?
    @Published var isLoading = true
    
    private var authStateSubscription: Task<Void, Never>?
    
    init() {
        self.session = nil
        setupAuthSubscription()
    }
    
    func setupAuthSubscription() {
        // Handle initial session check
        Task {
            do {
                self.session = try await SupabaseManager.client.auth.session
                self.isLoading = false
            } catch {
                self.session = nil
                self.isLoading = false
            }
        }
        
        // Listen for future changes
        authStateSubscription = Task { [weak self] in
            for await (event, session) in SupabaseManager.client.auth.authStateChanges {
                print("Auth Event: \(event)")
                self?.session = session
            }
        }
    }
    
    func signOut() async {
        do {
            try await SupabaseManager.client.auth.signOut()
            self.session = nil
            self.isLoading = false
        } catch {
            print("Error signing out: \(error)")
            self.isLoading = false
        }
    }
    
    deinit {
        authStateSubscription?.cancel()
    }
}
