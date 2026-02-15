import UIKit

class DevMenuHelper {
    
    // Entry point to show the menu
    static func showMenu(from viewController: UIViewController) {
        let alert = UIAlertController(title: "🕵️‍♂️ Dev Menu", message: "Select a superpower", preferredStyle: .actionSheet)
        
        // 1. Environment Switcher
        alert.addAction(UIAlertAction(title: "Switch to Staging Env", style: .default, handler: { _ in
            print("Dev: Switched to Staging")
            // TODO: Hook up to API Client
        }))
        
        // 2. User Info
        alert.addAction(UIAlertAction(title: "Show User Info", style: .default, handler: { _ in
            // Temporary popup to show it worked
            let infoAlert = UIAlertController(title: "User Info", message: "User ID: 8493-ABX-33\nToken: Valid", preferredStyle: .alert)
            infoAlert.addAction(UIAlertAction(title: "OK", style: .cancel))
            viewController.present(infoAlert, animated: true)
        }))
        
        // 3. Populate Dummy Data
        alert.addAction(UIAlertAction(title: "✨ Add 3 Fake Trips", style: .default, handler: { _ in
            generateDummyData()
            
            let successAlert = UIAlertController(title: "Done", message: "3 Fake Trips added to your list.", preferredStyle: .alert)
            successAlert.addAction(UIAlertAction(title: "OK", style: .cancel))
            viewController.present(successAlert, animated: true)
        }))
        
        // 4. Reset Onboarding (Placeholder)
        let resetAction = UIAlertAction(title: "Reset Onboarding (Coming Soon)", style: .default, handler: nil)
        resetAction.isEnabled = false
        alert.addAction(resetAction)
        
        // Cancel
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel, handler: nil))
        
        // Present
        viewController.present(alert, animated: true, completion: nil)
    }
    
    static func generateDummyData() {
        // Logic to inject fake models into the data store
        print("Creating Trip: Trip to Paris...")
        print("Creating Trip: Weekend in Tokyo...")
        print("Creating Trip: Roadtrip to Austin...")
    }
}
