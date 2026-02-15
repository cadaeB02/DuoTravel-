import SwiftUI

// The Standard Glass Container - Now with Theme Support
struct GlassBox<Content: View>: View {
    @EnvironmentObject var theme: ThemeManager
    let height: CGFloat?
    let content: Content
    
    init(height: CGFloat? = nil, @ViewBuilder content: () -> Content) {
        self.height = height
        self.content = content()
    }
    
    var body: some View {
        ZStack {
            // 1. Premium Liquid Base
            PremiumLiquidGlass(cornerRadius: 24)
            
            content
                .padding()
        }
        .frame(height: height)
    }
}

// The Small 1x1 Utility Tile - Now with Theme Support
struct SmallTile: View {
    @EnvironmentObject var theme: ThemeManager
    let icon: String
    let title: String
    let value: String
    
    var body: some View {
        ZStack {
            // 1. Premium Liquid Base
            PremiumLiquidGlass(cornerRadius: 24)
            
            VStack(alignment: .leading, spacing: 8) {
                Image(systemName: icon)
                    .font(.title2)
                    .foregroundColor(theme.getAccentColor())
                    .shadow(color: theme.getAccentColor().opacity(0.4), radius: 5)
                
                Spacer()
                
                Text(value)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(.white)
                
                Text(title.uppercased())
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(.white.opacity(0.4))
                    .tracking(1)
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(height: 110)
    }
}

// Glass Orb Back Button - Premium Navigation
struct GlassBackButton: View {
    var action: () -> Void
    
    var body: some View {
        Button(action: action) {
            ZStack {
                // 1. The Frosted Orb
                Circle()
                    .fill(.ultraThinMaterial)
                    .frame(width: 50, height: 50)
                    .shadow(color: .black.opacity(0.2), radius: 5, x: 0, y: 5)
                    // 2. Subtle Border for "Premium" feel
                    .overlay(
                        Circle()
                            .stroke(Color.white.opacity(0.1), lineWidth: 1)
                    )
                
                // 3. The Icon
                Image(systemName: "arrow.left")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundColor(.white)
            }
            .contentShape(Circle())
        }
        .buttonStyle(TouchFeedback())
    }
}
// Premium Liquid Glass Effect
struct PremiumLiquidGlass: View {
    @EnvironmentObject var theme: ThemeManager
    var cornerRadius: CGFloat = 40
    
    var body: some View {
        ZStack {
            // 1. The Blurring Base (Frosted Glass)
            RoundedRectangle(cornerRadius: cornerRadius)
                .fill(.ultraThinMaterial)
            
            // 2. The Tint Layer (User Personalization)
            RoundedRectangle(cornerRadius: cornerRadius)
                .fill(theme.getGlassColor().opacity(0.3)) // Reduced opacity for clarity
            
            // 3. The "Liquid" Shine (Top-Left Light Source)
            RoundedRectangle(cornerRadius: cornerRadius)
                .fill(
                    LinearGradient(
                        colors: [
                            .white.opacity(0.15), // Top reflection
                            .clear,
                            .black.opacity(0.1)  // Bottom depth
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
            
            // 4. The Specular Highlight (Rim Light)
            RoundedRectangle(cornerRadius: cornerRadius)
                .stroke(
                    LinearGradient(
                        colors: [
                            .white.opacity(0.6), // Bright top rim
                            .white.opacity(0.1),
                            .clear,
                            .white.opacity(0.2)  // Bottom catch light
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1
                )
        }
        .shadow(color: .black.opacity(0.2), radius: 15, x: 0, y: 10) // Drop shadow for float
    }
}
