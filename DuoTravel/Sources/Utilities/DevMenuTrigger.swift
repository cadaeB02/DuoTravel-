import SwiftUI
import UIKit

/// A transparent view that captures triple-taps to show the dev menu
struct DevMenuTrigger: UIViewRepresentable {
    
    func makeUIView(context: Context) -> UIView {
        let view = UIView()
        view.backgroundColor = .clear
        
        let tapGesture = UITapGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.handleDevTap))
        tapGesture.numberOfTapsRequired = 3
        
        // CRITICAL FIX: Allow touches to pass through to buttons
        tapGesture.cancelsTouchesInView = false
        
        view.addGestureRecognizer(tapGesture)
        
        return view
    }
    
    func updateUIView(_ uiView: UIView, context: Context) {}
    
    func makeCoordinator() -> Coordinator {
        Coordinator()
    }
    
    class Coordinator: NSObject {
        @objc func handleDevTap() {
            // Find the top-most view controller to present from
            guard let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
                  let rootVC = windowScene.windows.first?.rootViewController else {
                return
            }
            
            // Get the topmost presented controller
            var topVC = rootVC
            while let presented = topVC.presentedViewController {
                topVC = presented
            }
            
            DevMenuHelper.showMenu(from: topVC)
        }
    }
}

/// View modifier to add dev menu trigger to any view
struct DevMenuModifier: ViewModifier {
    func body(content: Content) -> some View {
        content.overlay(
            DevMenuTrigger()
                .allowsHitTesting(false) // Let touches pass through to content
        )
    }
}

extension View {
    /// Adds a triple-tap gesture to show the dev menu
    func devMenuEnabled() -> some View {
        self.modifier(DevMenuModifier())
    }
}
