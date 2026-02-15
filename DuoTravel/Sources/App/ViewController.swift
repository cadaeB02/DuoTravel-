import UIKit
import SwiftUI

class ViewController: UIViewController {

    override func viewDidLoad() {
        super.viewDidLoad()
        
        // 1. Setup the Root View
        let rootView = RootContentView()
        
        // 2. Create the Hosting Controller
        let controller = UIHostingController(rootView: rootView)
        
        // 3. Add as a Child View Controller
        addChild(controller)
        view.addSubview(controller.view)
        
        // 4. THE FIX: Strict Auto Layout Constraints
        controller.view.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            controller.view.topAnchor.constraint(equalTo: view.topAnchor),
            controller.view.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            controller.view.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            controller.view.trailingAnchor.constraint(equalTo: view.trailingAnchor)
        ])
        
        // 5. Notify system that the move is complete
        controller.didMove(toParent: self)
    }
}
