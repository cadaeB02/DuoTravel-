import SwiftUI

struct CustomTabBar: View {
    @Binding var selectedTab: Int
    @Binding var isCommanderExpanded: Bool
    @EnvironmentObject var theme: ThemeManager
    @Namespace private var animation
    
    // Configuration
    var onJumpUp: () -> Void
    
    var body: some View {
        HStack(spacing: 0) {
            // Tab 1: Trips
            TabBarButton(icon: "map.fill", title: "Trips", tabIndex: 0, selectedTab: $selectedTab, namespace: animation)
            
            // Tab 2: Wallet
            TabBarButton(icon: "wallet.pass.fill", title: "Wallet", tabIndex: 1, selectedTab: $selectedTab, namespace: animation)
            
            // Center Spacing for Commander Button
            Spacer().frame(width: 70)
            
            // Tab 3: Duo
            TabBarButton(icon: "message.fill", title: "Duo", tabIndex: 3, selectedTab: $selectedTab, namespace: animation)
            
            // Tab 4: Profile
            TabBarButton(icon: "person.circle.fill", title: "Profile", tabIndex: 4, selectedTab: $selectedTab, namespace: animation)
        }
        .padding(.horizontal, 10)
        .frame(height: 80)
        .background(
            // The Static Glass Dock (Container)
            ZStack {
                RoundedRectangle(cornerRadius: 40)
                    .fill(.ultraThinMaterial)
                
                // Subtle border for the container
                RoundedRectangle(cornerRadius: 40)
                    .stroke(Color.white.opacity(0.1), lineWidth: 1)
            }
        )
        // The Floating Commander Button
        .overlay(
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
            .offset(y: -5) // Slight offset for visual balance
            , alignment: .center
        )
        .padding(.horizontal, 16)
        .padding(.bottom, 10)
    }
}

// Sub-view for individual Tab Buttons to handle the Sliding Logic
struct TabBarButton: View {
    var icon: String
    var title: String
    var tabIndex: Int
    @Binding var selectedTab: Int
    var namespace: Namespace.ID
    
    var body: some View {
        Button(action: {
            withAnimation(.spring(response: 0.4, dampingFraction: 0.6)) {
                selectedTab = tabIndex
            }
        }) {
            VStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.title2)
                    .foregroundColor(selectedTab == tabIndex ? .white : .gray.opacity(0.7))
                    .scaleEffect(selectedTab == tabIndex ? 1.1 : 1.0)
                
                Text(title)
                    .font(.caption2)
                    .foregroundColor(selectedTab == tabIndex ? .white : .gray.opacity(0.7))
            }
            .frame(maxWidth: .infinity)
            .frame(height: 60)
            .background(
                ZStack {
                    if selectedTab == tabIndex {
                        // The Sliding Liquid Glass Capsule
                        PremiumLiquidGlass(cornerRadius: 30)
                            .matchedGeometryEffect(id: "TabBackground", in: namespace)
                    }
                }
            )
        }
    }
}
