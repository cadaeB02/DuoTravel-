import SwiftUI

struct PackingListView: View {
    let tripId: UUID
    @ObservedObject var packingService: PackingService
    
    @Environment(\.dismiss) var dismiss
    @State private var newItemName = ""
    @State private var showWizard = false
    @State private var showRepackConfirmation = false
    @Namespace private var spatialNamespace
    
    // Split items into two categories for vertical sections
    var unpackedItems: [PackingItem] {
        packingService.items.filter { !$0.isChecked }
    }
    
    var packedItems: [PackingItem] {
        packingService.items.filter { $0.isChecked }
    }
    
    var body: some View {
        ZStack {
            // MARK: - Deep Background
            Color.black.edgesIgnoringSafeArea(.all)
            MeshGradientView(color1: .blue.opacity(0.15), color2: .purple.opacity(0.15))
                .opacity(0.5)
                .edgesIgnoringSafeArea(.all)
            
            VStack(spacing: 0) {
                // MARK: - Header (Premium Glass)
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Inventory")
                            .font(.system(size: 12, weight: .black, design: .rounded))
                            .foregroundColor(.blue.opacity(0.8))
                        Text("Packing List")
                            .font(.system(size: 32, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                    }
                    
                    Spacer()
                    
                    HStack(spacing: 12) {
                        // Repack Button
                        Button(action: { 
                            hapticClick(.medium)
                            showRepackConfirmation = true 
                        }) {
                            Image(systemName: "arrow.counterclockwise")
                                .font(.system(size: 16, weight: .bold))
                                .foregroundColor(.white)
                                .frame(width: 44, height: 44)
                                .background(PremiumLiquidGlass(cornerRadius: 22))
                        }
                        .buttonStyle(TouchFeedback())
                        
                        // Wizard Button
                        Button(action: { 
                            hapticClick(.medium)
                            showWizard = true 
                        }) {
                            Image(systemName: "wand.and.stars")
                                .font(.system(size: 16, weight: .bold))
                                .foregroundColor(.white)
                                .frame(width: 44, height: 44)
                                .background(PremiumLiquidGlass(cornerRadius: 22))
                        }
                        .buttonStyle(TouchFeedback())
                        
                        // Close Button
                        Button(action: { dismiss() }) {
                            Image(systemName: "xmark")
                                .font(.system(size: 18, weight: .bold))
                                .foregroundColor(.white.opacity(0.8))
                                .frame(width: 44, height: 44)
                                .background(PremiumLiquidGlass(cornerRadius: 22))
                        }
                        .buttonStyle(TouchFeedback())
                    }
                }
                .padding(.horizontal)
                .padding(.top, 20)
                .padding(.bottom, 10)
                
                // MARK: - Vertical Checklist
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 24) {
                        
                        // Progress Bar Mini
                        ProgressGlassCard(progress: packingService.getProgress(), count: packingService.items.count)
                            .padding(.horizontal)
                        
                        if packingService.items.isEmpty {
                            EmptySuitcaseView(onShowWizard: { showWizard = true })
                        } else {
                            VStack(alignment: .leading, spacing: 30) {
                                
                                // --- TO PACK SECTION ---
                                if !unpackedItems.isEmpty {
                                    VStack(alignment: .leading, spacing: 12) {
                                        HStack {
                                            Text("NEEDED")
                                                .font(.system(size: 11, weight: .black))
                                                .foregroundColor(.blue.opacity(0.8))
                                                .tracking(1)
                                            Spacer()
                                            Text("\(unpackedItems.count)")
                                                .font(.system(size: 11, weight: .bold))
                                                .foregroundColor(.white.opacity(0.3))
                                        }
                                        .padding(.horizontal, 8)
                                        
                                        VStack(spacing: 12) {
                                            ForEach(unpackedItems) { item in
                                                ChecklistItemTile(
                                                    item: item,
                                                    onToggle: { toggle(item) },
                                                    onDelete: { delete(item) }
                                                )
                                                .transition(.move(edge: .leading).combined(with: .opacity))
                                            }
                                        }
                                    }
                                }
                                
                                // --- PACKED SECTION ---
                                if !packedItems.isEmpty {
                                    VStack(alignment: .leading, spacing: 12) {
                                        HStack {
                                            Text("PACKED")
                                                .font(.system(size: 11, weight: .black))
                                                .foregroundColor(.green.opacity(0.6))
                                                .tracking(1)
                                            Spacer()
                                            Text("\(packedItems.count)")
                                                .font(.system(size: 11, weight: .bold))
                                                .foregroundColor(.white.opacity(0.2))
                                        }
                                        .padding(.horizontal, 8)
                                        
                                        VStack(spacing: 12) {
                                            ForEach(packedItems) { item in
                                                ChecklistItemTile(
                                                    item: item,
                                                    onToggle: { toggle(item) },
                                                    onDelete: { delete(item) }
                                                )
                                                .transition(.move(edge: .trailing).combined(with: .opacity))
                                            }
                                        }
                                    }
                                }
                            }
                            .padding(.horizontal)
                        }
                        
                        Spacer(minLength: 120)
                    }
                    .animation(.spring(response: 0.4, dampingFraction: 0.75), value: packingService.items)
                }
            }
            
            // MARK: - Floating Quick Add
            VStack {
                Spacer()
                ZStack {
                    PremiumLiquidGlass(cornerRadius: 24)
                        .frame(height: 56)
                        .shadow(color: .black.opacity(0.4), radius: 10, y: 5)
                    
                    HStack {
                        Image(systemName: "plus.circle.fill")
                            .foregroundColor(.blue)
                            .padding(.leading, 16)
                        
                        TextField("Add something else...", text: $newItemName)
                            .font(.system(size: 16, weight: .medium, design: .rounded))
                            .foregroundColor(.white)
                            .submitLabel(.done)
                            .onSubmit { addNewItem() }
                        
                        if !newItemName.isEmpty {
                            Button(action: addNewItem) {
                                Text("Add")
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundColor(.white)
                                    .padding(.horizontal, 16)
                                    .padding(.vertical, 8)
                                    .background(Capsule().fill(Color.blue))
                            }
                            .padding(.trailing, 8)
                            .transition(.scale.combined(with: .opacity))
                        }
                    }
                }
                .padding(.horizontal)
                .padding(.bottom, 30)
                .background(
                    LinearGradient(colors: [.black.opacity(0), .black], startPoint: .top, endPoint: .bottom)
                        .frame(height: 120)
                        .ignoresSafeArea()
                )
            }
        }
        .onAppear {
            if packingService.items.isEmpty {
                Task { await packingService.fetchItems(for: tripId) }
            }
        }
        .sheet(isPresented: $showWizard) {
            PackingWizardView(tripId: tripId, packingService: packingService, isPresented: $showWizard)
        }
        .alert(isPresented: $showRepackConfirmation) {
            Alert(
                title: Text("Repack for Return?"),
                message: Text("Uncheck all items to start repacking."),
                primaryButton: .default(Text("Yes, Reset"), action: {
                    performRepack()
                }),
                secondaryButton: .cancel()
            )
        }
    }
    
    private func performRepack() {
        Task {
            await packingService.resetAllItems(for: tripId)
        }
    }
    
    private func toggle(_ item: PackingItem) {
        hapticClick(.light)
        Task { await packingService.toggleItem(item) }
    }
    
    private func delete(_ item: PackingItem) {
        hapticClick(.medium)
        Task { await packingService.deleteItem(item) }
    }
    
    private func addNewItem() {
        guard !newItemName.isEmpty else { return }
        Task {
            await packingService.addItem(name: newItemName, category: "General", tripId: tripId)
            withAnimation { newItemName = "" }
        }
    }
    
    private func hapticClick(_ style: UIImpactFeedbackGenerator.FeedbackStyle) {
        let generator = UIImpactFeedbackGenerator(style: style)
        generator.impactOccurred()
    }
}

// MARK: - Premium Checklist Tile
struct ChecklistItemTile: View {
    let item: PackingItem
    let onToggle: () -> Void
    let onDelete: () -> Void
    
    var body: some View {
        Button(action: onToggle) {
            ZStack {
                // High Contrast Glass Base
                PremiumLiquidGlass(cornerRadius: 20)
                    .opacity(item.isChecked ? 0.3 : 1.0)
                    .overlay(
                        RoundedRectangle(cornerRadius: 20)
                            .stroke(item.isChecked ? Color.clear : Color.white.opacity(0.15), lineWidth: 1)
                    )
                
                HStack(spacing: 16) {
                    // Custom Checkbox
                    ZStack {
                        Circle()
                            .stroke(item.isChecked ? Color.green.opacity(0.5) : Color.white.opacity(0.3), lineWidth: 2)
                            .frame(width: 26, height: 26)
                        
                        if item.isChecked {
                            Circle()
                                .fill(Color.green.opacity(0.2))
                                .frame(width: 18, height: 18)
                            Image(systemName: "checkmark")
                                .font(.system(size: 12, weight: .black))
                                .foregroundColor(.green)
                        }
                    }
                    
                    VStack(alignment: .leading, spacing: 4) {
                        Text(item.itemName)
                            .font(.system(size: 18, weight: .semibold, design: .rounded))
                            .foregroundColor(item.isChecked ? .white.opacity(0.3) : .white)
                            .strikethrough(item.isChecked)
                        
                        Text(item.category)
                            .font(.system(size: 10, weight: .bold))
                            .foregroundColor(item.isChecked ? .white.opacity(0.1) : .white.opacity(0.4))
                    }
                    
                    Spacer()
                    
                    if !item.isChecked {
                        Image(systemName: "chevron.right")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(.white.opacity(0.1))
                    }
                }
                .padding(.horizontal, 22)
            }
            .frame(height: 76)
            .contentShape(Rectangle())
        }
        .buttonStyle(TouchFeedback())
        .contextMenu {
            // NEW: Long Press to delete as requested
            Button(role: .destructive, action: onDelete) {
                Label("Delete \(item.itemName)", systemImage: "trash")
            }
        }
    }
}

// MARK: - Progress Card (Glass)
struct ProgressGlassCard: View {
    let progress: Double
    let count: Int
    
    var body: some View {
        ZStack {
            PremiumLiquidGlass(cornerRadius: 24)
                .overlay(RoundedRectangle(cornerRadius: 24).stroke(Color.white.opacity(0.1), lineWidth: 1))
            
            HStack(spacing: 20) {
                // Large Circular Gauge
                ZStack {
                    Circle()
                        .stroke(Color.white.opacity(0.05), lineWidth: 6)
                    Circle()
                        .trim(from: 0, to: progress)
                        .stroke(
                            LinearGradient(colors: [.blue, .purple], startPoint: .top, endPoint: .bottom),
                            style: StrokeStyle(lineWidth: 6, lineCap: .round)
                        )
                        .rotationEffect(.degrees(-90))
                        .shadow(color: .blue.opacity(0.3), radius: 5)
                }
                .frame(width: 50, height: 50)
                
                VStack(alignment: .leading, spacing: 4) {
                    Text("\(Int(progress * 100))% READY")
                        .font(.system(size: 12, weight: .black))
                        .foregroundColor(.blue.opacity(0.8))
                        .tracking(1)
                    
                    let remaining = count - Int(Double(count) * progress)
                    Text(remaining == 0 ? "Perfectly Packed" : "\(remaining) items to find")
                        .font(.system(size: 17, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                }
                Spacer()
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 20)
        }
        .frame(height: 90)
    }
}

// MARK: - Empty State View
struct EmptySuitcaseView: View {
    let onShowWizard: () -> Void
    
    var body: some View {
        VStack(spacing: 30) {
            ZStack {
                Circle()
                    .fill(.ultraThinMaterial)
                    .frame(width: 160, height: 160)
                    .overlay(Circle().stroke(Color.white.opacity(0.1), lineWidth: 1))
                
                Image(systemName: "suitcase.fill")
                    .font(.system(size: 60))
                    .foregroundStyle(
                        LinearGradient(colors: [.white, .white.opacity(0.4)], startPoint: .top, endPoint: .bottom)
                    )
                    .shadow(color: .blue.opacity(0.3), radius: 10)
            }
            
            VStack(spacing: 12) {
                Text("Your bag is waiting.")
                    .font(.system(size: 24, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                Text("Start your trip by building a packing list.\nYou can use our magic wizard to save time.")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundColor(.white.opacity(0.5))
                    .multilineTextAlignment(.center)
            }
            
            Button(action: onShowWizard) {
                HStack {
                    Image(systemName: "wand.and.stars")
                    Text("Summon Packing Wizard")
                }
                .font(.system(size: 16, weight: .bold))
                .foregroundColor(.white)
                .padding(.horizontal, 30)
                .padding(.vertical, 16)
                .background(PremiumLiquidGlass(cornerRadius: 20))
                .overlay(RoundedRectangle(cornerRadius: 20).stroke(Color.white.opacity(0.2), lineWidth: 1))
            }
            .buttonStyle(TouchFeedback())
        }
        .padding(.top, 40)
    }
}
