import SwiftUI

public class ThemeManager: ObservableObject {
    // 1. The Global Tint (Buttons, Icons)
    @AppStorage("accentColorName") public var accentColorName: String = "Blue"
    @Published public var shouldHideTabBar: Bool = false
    
    public init() {}
    
    // 2. The Glass Background Tint
    @AppStorage("glassOpacity") public var glassOpacity: Double = 0.0
    @AppStorage("glassTintName") public var glassTintName: String = "White"
    
    // Helper to get the actual Color from the saved name
    public func getAccentColor() -> Color {
        return color(from: accentColorName)
    }
    
    public func getGlassColor() -> Color {
        return color(from: glassTintName).opacity(glassOpacity)
    }
    
    // Simple Preset Mapper
    private func color(from name: String) -> Color {
        switch name {
        case "Blue": return .blue
        case "Green": return .green
        case "Orange": return .orange
        case "Pink": return .pink
        case "Purple": return .purple
        case "Red": return .red
        case "White": return .white
        case "Black": return .black
        default: return .blue
        }
    }
}
