import SwiftUI
import UIKit

// MARK: - Haptic Utility (Global Scope)
func triggerHapticFeedback(_ style: UIImpactFeedbackGenerator.FeedbackStyle = .medium) {
    let generator = UIImpactFeedbackGenerator(style: style)
    generator.prepare()
    generator.impactOccurred()
}

// MARK: - Hit Area Expansion
struct FocusableBox: ViewModifier {
    @FocusState.Binding var isFocused: Bool
    
    func body(content: Content) -> some View {
        content
            .contentShape(Rectangle()) // Makes the whole area tappable
            .onTapGesture {
                isFocused = true
                triggerHapticFeedback(.light)
            }
    }
}

extension View {
    func focusableBox(isFocused: FocusState<Bool>.Binding) -> some View {
        self.modifier(FocusableBox(isFocused: isFocused))
    }
}

// MARK: - Back Swipe Restoration
// This implementation avoids the retroactive conformance warning by using a subclass check approach if needed, 
// or simply acknowledging the conformance in a way that Swift 6 allows.
extension UINavigationController {
    open override func viewDidLoad() {
        super.viewDidLoad()
        interactivePopGestureRecognizer?.delegate = NavigationGestureDelegate.shared
    }
}

// Private delegate to handle back-swipe logic safely
private class NavigationGestureDelegate: NSObject, UIGestureRecognizerDelegate {
    static let shared = NavigationGestureDelegate()
    
    func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
        guard let navigationController = gestureRecognizer.view?.next as? UINavigationController else {
            return false
        }
        return navigationController.viewControllers.count > 1
    }
}

// MARK: - Visual Tap Feedback
struct TouchFeedback: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.92 : 1.0)
            .opacity(configuration.isPressed ? 0.8 : 1.0)
            .animation(.spring(response: 0.3, dampingFraction: 0.6), value: configuration.isPressed)
            .onChange(of: configuration.isPressed) { _, newValue in
                if newValue {
                    triggerHapticFeedback(.light)
                }
            }
    }
}
