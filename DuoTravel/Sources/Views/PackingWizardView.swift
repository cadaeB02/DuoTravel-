import SwiftUI

struct PackingWizardView: View {
    let tripId: UUID
    @ObservedObject var packingService: PackingService
    @Binding var isPresented: Bool
    
    @State private var selectedPacks: Set<String> = []
    
    struct StarterPack: Identifiable {
        let id = UUID()
        let name: String
        let icon: String
        let items: [String]
    }
    
    let starterPacks = [
        StarterPack(name: "Essentials", icon: "briefcase.fill", items: ["Toothbrush", "Toothpaste", "Deodorant", "Chargers", "Underwear", "Pyjamas", "Passport", "Wallet"]),
        StarterPack(name: "Beach", icon: "sun.max.fill", items: ["Swimsuit", "Sunscreen", "Towel", "Flip Flops", "Sunglasses", "Hat"]),
        StarterPack(name: "Tech", icon: "laptopcomputer", items: ["Laptop", "Headphones", "Power Bank", "Cables", "Adapter"]),
        StarterPack(name: "Cold Weather", icon: "snowflake", items: ["Jacket", "Scarf", "Gloves", "Boots", "Thermal Layer"]),
        StarterPack(name: "Camping", icon: "tent.fill", items: ["Tent", "Sleeping Bag", "Flashlight", "Bug Spray", "First Aid Kit"]),
        StarterPack(name: "Gym/Active", icon: "figure.run", items: ["Running Shoes", "Shorts", "Water Bottle", "Headband"])
    ]
    
    var body: some View {
        ZStack {
            // 1. Background (Liquid Glass + Mesh Gradient)
            PremiumLiquidGlass(cornerRadius: 0)
                .edgesIgnoringSafeArea(.all)
                .overlay(    
                    MeshGradientView(color1: .blue.opacity(0.2), color2: .purple.opacity(0.2))
                        .opacity(0.4)
                )
            
            VStack(spacing: 20) {
                // Header
                Text("Packing Wizard 🧙‍♂️")
                    .font(.largeTitle).bold()
                    .foregroundColor(.white)
                    .shadow(color: .black.opacity(0.3), radius: 5)
                    .padding(.top, 40)
                
                Text("Select starter packs to auto-fill your list.")
                    .font(.body)
                    .foregroundColor(.white.opacity(0.8))
                
                // Grid
                ScrollView {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 16)], spacing: 16) {
                        ForEach(starterPacks) { pack in
                            PackSelectionTile(
                                pack: pack,
                                isSelected: selectedPacks.contains(pack.name),
                                onTap: { togglePack(pack.name) }
                            )
                        }
                    }
                    .padding()
                }
                
                // Add Button
                Button(action: addSelectedPacks) {
                    HStack {
                        if selectedPacks.isEmpty {
                            Text("Skip")
                        } else {
                            Text("Add \(selectedPacks.count) Packs")
                            Image(systemName: "arrow.right")
                        }
                    }
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(
                        RoundedRectangle(cornerRadius: 16)
                            .fill(selectedPacks.isEmpty ? Color.gray.opacity(0.3) : Color.blue)
                    )
                    .foregroundColor(.white)
                    .contentShape(Rectangle()) // Ensure tap works
                }
                .buttonStyle(TouchFeedback())
                .padding()
            }
        }
    }
    
    func togglePack(_ name: String) {
        if selectedPacks.contains(name) {
            selectedPacks.remove(name)
        } else {
            selectedPacks.insert(name)
        }
    }
    
    func addSelectedPacks() {
        Task {
            for pack in starterPacks where selectedPacks.contains(pack.name) {
                // Bulk add items using the new bulk API (to be added to Service if not exists, or loop)
                // For now, looping is safe since it's local async
                await packingService.addItems(pack.items, category: pack.name, tripId: tripId)
            }
            // Close sheet
            isPresented = false
        }
    }
}

// MARK: - Selection Tile Component
struct PackSelectionTile: View {
    let pack: PackingWizardView.StarterPack
    let isSelected: Bool
    let onTap: () -> Void
    
    var body: some View {
        Button(action: onTap) {
            ZStack {
                // Background: Standard Glass vs Selected Active Glass
                if isSelected {
                    RoundedRectangle(cornerRadius: 20)
                        .fill(Color.blue.opacity(0.3))
                        .overlay(RoundedRectangle(cornerRadius: 20).stroke(Color.white.opacity(0.5), lineWidth: 2))
                        .shadow(color: .blue.opacity(0.5), radius: 10)
                } else {
                    PremiumLiquidGlass(cornerRadius: 20)
                }
                
                VStack(spacing: 12) {
                    Image(systemName: pack.icon)
                        .font(.system(size: 32))
                        .foregroundColor(isSelected ? .white : .white.opacity(0.7))
                        .scaleEffect(isSelected ? 1.1 : 1.0)
                        .animation(.spring(), value: isSelected)
                    
                    Text(pack.name)
                        .font(.headline)
                        .foregroundColor(isSelected ? .white : .white.opacity(0.8))
                }
                .padding()
            }
            .frame(height: 120)
            .contentShape(Rectangle()) // CRITICAL: Fixes glitchy touches
        }
        .buttonStyle(TouchFeedback()) // Scale effect on press
    }
}
