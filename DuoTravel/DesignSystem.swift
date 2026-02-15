import SwiftUI

// MARK: - Glass Button Style
struct GlassButtonStyle: ButtonStyle {
    var color: Color = .blue
    
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .padding(.vertical, 14)
            .padding(.horizontal, 24)
            .background(
                ZStack {
                    RoundedRectangle(cornerRadius: 16)
                        .fill(.ultraThinMaterial)
                    
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(
                            LinearGradient(
                                colors: [color.opacity(0.6), color.opacity(0.1)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 1
                        )
                }
            )
            .scaleEffect(configuration.isPressed ? 0.98 : 1.0)
            .animation(.spring(response: 0.3, dampingFraction: 0.6), value: configuration.isPressed)
            .shadow(color: color.opacity(configuration.isPressed ? 0.1 : 0.2), radius: 10, x: 0, y: 5)
    }
}

// MARK: - Mesh Gradient Background
struct MeshGradientView: View {
    @State private var t: CGFloat = 0.0
    private let timer = Timer.publish(every: 0.05, on: .main, in: .common).autoconnect()
    
    var color1: Color = .blue
    var color2: Color = .purple
    
    var body: some View {
        ZStack {
            color1.opacity(0.4)
                .edgesIgnoringSafeArea(.all)
            
            TimelineView(.animation) { timeline in
                Canvas { context, size in
                    // We can't use real MeshGradient here as it's iOS 18+
                    // We'll simulate it with blurred shapes for compatibility
                    let now = timeline.date.timeIntervalSinceReferenceDate
                    
                    for i in 0..<3 {
                        let x = size.width * (0.5 + 0.3 * cos(now * 0.5 + Double(i)))
                        let y = size.height * (0.5 + 0.3 * sin(now * 0.7 + Double(i)))
                        
                        context.fill(
                            Path(ellipseIn: CGRect(x: x - 150, y: y - 150, width: 300, height: 300)),
                            with: .radialGradient(
                                Gradient(colors: [color2.opacity(0.3), .clear]),
                                center: CGPoint(x: x, y: y),
                                startRadius: 0,
                                endRadius: 150
                            )
                        )
                    }
                }
            }
            .blur(radius: 60)
        }
    }
}


// MARK: - View Modifiers
extension View {
    func glassCard(color: Color = .white.opacity(0.1)) -> some View {
        self
            .padding()
            .background(.ultraThinMaterial)
            .cornerRadius(20)
            .overlay(
                RoundedRectangle(cornerRadius: 20)
                    .stroke(Color.white.opacity(0.1), lineWidth: 1)
            )
    }
    
    func neonBlueGlow() -> some View {
        self
            .shadow(color: Color.blue.opacity(0.6), radius: 10, x: 0, y: 0)
            .shadow(color: Color.blue.opacity(0.3), radius: 20, x: 0, y: 0)
    }
}
