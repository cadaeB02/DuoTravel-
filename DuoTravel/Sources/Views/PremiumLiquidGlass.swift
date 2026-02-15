import SwiftUI

// PREMIUM LIQUID GLASS EFFECT (Refractive Lens)
// Simulates a clear, high-gloss 3D glass bubble.
struct PremiumLiquidGlass: View {
    @EnvironmentObject var theme: ThemeManager
    var cornerRadius: CGFloat = 40
    
    var body: some View {
        ZStack {
            // 1. The Refractive Base (Clear Distortion)
            // Lighter material for "clearer" glass
            RoundedRectangle(cornerRadius: cornerRadius)
                .fill(.ultraThinMaterial)
                .opacity(0.8) // Slightly see-through
            
            // 2. The Tint (Subtle)
            RoundedRectangle(cornerRadius: cornerRadius)
                .fill(theme.getGlassColor().opacity(0.15))
            
            // 3. The "Lens" Shine (Radial Gradient for 3D Bubble effect)
            RoundedRectangle(cornerRadius: cornerRadius)
                .fill(
                    RadialGradient(
                        colors: [
                            .white.opacity(0.4), // Center highlight (bulge)
                            .clear
                        ],
                        center: .topLeading,
                        startRadius: 0,
                        endRadius: 80
                    )
                )
            
            // 4. Strong Specular Highlights (Glossy Reflection)
            RoundedRectangle(cornerRadius: cornerRadius)
                .fill(
                    LinearGradient(
                        colors: [
                            .white.opacity(0.3), // Top gloss
                            .clear,
                            .clear,
                            .white.opacity(0.1) // Bottom reflection
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
            
            // 5. The Glass Rim (Defined Edge)
            RoundedRectangle(cornerRadius: cornerRadius)
                .strokeBorder(
                    LinearGradient(
                        colors: [
                            .white.opacity(0.9), // Sharp top edge
                            .white.opacity(0.2),
                            .white.opacity(0.05),
                            .white.opacity(0.4) // Bottom catch light
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1.5
                )
        }
        // 6. Refraction Shadow (The "shadow" cast by the glass lens itself)
        .shadow(color: theme.getGlassColor().opacity(0.3), radius: 10, x: 0, y: 5)
        .shadow(color: .black.opacity(0.15), radius: 4, x: 0, y: 2)
    }
}
