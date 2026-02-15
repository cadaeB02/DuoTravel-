import Foundation

// App Configuration
// Toggle offlineMode to run without Supabase
struct AppConfig {
    static let offlineMode = false  // Set to false when ready to use Supabase
}

import SwiftUI
// MARK: - Color Hex Extension
extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3: // RGB (12-bit)
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6: // RGB (24-bit)
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8: // ARGB (32-bit)
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, 255, 87, 51) // Default orange
        }
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}

import Supabase
struct SupabaseManager {
    static let client = SupabaseClient(
        supabaseURL: URL(string: Secrets.supaURL)!,
        supabaseKey: Secrets.supaKey,
        options: SupabaseClientOptions(
            auth: .init(
                autoRefreshToken: true,
                // This ensures we get the local session immediately
                emitLocalSessionAsInitialSession: true
            ),
            realtime: .init(
                heartbeatInterval: 15
            )
        )
    )
}
