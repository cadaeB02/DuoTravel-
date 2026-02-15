import SwiftUI
import UIKit

/// Custom hosting controller that adds a triple-tap gesture for the dev menu
class DevHostingController<Content: View>: UIHostingController<Content> {
    
    override func viewDidLoad() {
        super.viewDidLoad()
        setupDevTrigger()
    }
    
    func setupDevTrigger() {
        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(handleDevTap))
        tapGesture.numberOfTapsRequired = 3
        self.view.addGestureRecognizer(tapGesture)
        self.view.isUserInteractionEnabled = true
    }
    
    @objc func handleDevTap() {
        DevMenuHelper.showMenu(from: self)
    }
}
