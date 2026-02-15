import SwiftUI
import PhotosUI

struct TicketWalletView: View {
    let trip: Trip
    @StateObject private var storageService = StorageService()
    @State private var attachments: [StorageService.Attachment] = []
    @State private var selectedItems: [PhotosPickerItem] = []
    @State private var isLoading = false
    @State private var fullscreenImage: URL? = nil // For detail view
    @Environment(\.dismiss) var dismiss
    
    @State private var searchText = ""
    @State private var isRenaming = false
    @State private var attachmentToRename: StorageService.Attachment?
    @State private var newNameInput = ""
    
    // Grid Layout
    let columns = [
        GridItem(.adaptive(minimum: 150), spacing: 16)
    ]
    
    var filteredAttachments: [StorageService.Attachment] {
        if searchText.isEmpty {
            return attachments
        } else {
            return attachments.filter { $0.fileName.localizedCaseInsensitiveContains(searchText) }
        }
    }

    var body: some View {
        NavigationView {
            ZStack(alignment: .bottom) { // Align content to bottom for search bar
                Color.black.edgesIgnoringSafeArea(.all)
                
                VStack(spacing: 0) { // Main content
                    ScrollView {
                        VStack(spacing: 20) {
                            // Header
                            HStack {
                                Text("Ticket Wallet")
                                    .font(.largeTitle).bold()
                                    .foregroundColor(.white)
                                Spacer()
                                Button(action: { dismiss() }) {
                                    Image(systemName: "xmark.circle.fill")
                                        .font(.title)
                                        .foregroundColor(.gray)
                                }
                            }
                            .padding(.horizontal)
                            .padding(.top, 20)
                            
                            // Grid
                            LazyVGrid(columns: columns, spacing: 16) {
                                // Upload Button
                                PhotosPicker(selection: $selectedItems, matching: .images) {
                                    VStack {
                                        Image(systemName: "plus")
                                            .font(.largeTitle)
                                            .foregroundColor(.blue)
                                        Text("Add Ticket")
                                            .font(.caption)
                                            .foregroundColor(.blue)
                                    }
                                    .frame(height: 180)
                                    .frame(maxWidth: .infinity)
                                    .background(Color.white.opacity(0.1))
                                    .cornerRadius(16)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 16)
                                            .stroke(Color.blue.opacity(0.5), style: StrokeStyle(lineWidth: 2, dash: [5]))
                                    )
                                }
                                
                                // Attachments
                                ForEach(filteredAttachments) { attachment in
                                    if let url = attachment.url {
                                        Button(action: { fullscreenImage = url }) {
                                            VStack {
                                                AsyncImage(url: url) { phase in
                                                    if let image = phase.image {
                                                        image
                                                            .resizable()
                                                            .scaledToFill()
                                                    } else if let error = phase.error {
                                                        ZStack {
                                                            Color.red.opacity(0.3)
                                                            Text("Err: \(error.localizedDescription)")
                                                                .font(.caption2)
                                                                .foregroundColor(.white)
                                                        }
                                                    } else {
                                                        ProgressView()
                                                    }
                                                }
                                                .frame(height: 140)
                                                .frame(maxWidth: .infinity)
                                                .cornerRadius(16)
                                                .clipped()
                                                
                                                // File Name (Editable)
                                                Text(attachment.fileName)
                                                    .font(.caption)
                                                    .foregroundColor(.white)
                                                    .lineLimit(1)
                                                    .padding(.top, 4)
                                            }
                                        }
                                        .contextMenu {
                                            Button(action: {
                                                attachmentToRename = attachment
                                                newNameInput = attachment.fileName
                                                isRenaming = true
                                            }) {
                                                Label("Rename", systemImage: "pencil")
                                            }
                                        }
                                    }
                                }
                            }
                            .padding()
                            .padding(.bottom, 80) // Space for search bar
                        }
                    }
                }
                
                // --- Search Bar ---
                VStack {
                    Spacer()
                    HStack {
                        Image(systemName: "magnifyingglass")
                            .foregroundColor(.gray)
                        TextField("Search tickets...", text: $searchText)
                            .foregroundColor(.white)
                    }
                    .padding()
                    .background(.ultraThinMaterial)
                    .cornerRadius(16)
                    .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.white.opacity(0.2), lineWidth: 1))
                    .padding()
                    .padding(.bottom, 10) // Lift slightly
                }
                
                // Loading Logic
                if isLoading {
                    Color.black.opacity(0.5).edgesIgnoringSafeArea(.all)
                    ProgressView().tint(.white)
                }
            }
            .navigationBarHidden(true)
            .onAppear { loadAttachments() }
            .onAppear { loadAttachments() }
            .onChange(of: selectedItems) { _, newItems in
                uploadSelectedImages(newItems)
            }
            .alert("Rename Ticket", isPresented: $isRenaming) {
                TextField("New Name", text: $newNameInput)
                Button("Save") {
                    if let att = attachmentToRename {
                        renameAttachment(att)
                    }
                }
                Button("Cancel", role: .cancel) { }
            } message: {
                Text("Enter a new name for this ticket.")
            }
            // Fullscreen Detail
            .overlay(
                Group {
                    if let url = fullscreenImage {
                        ZStack {
                            Color.black.edgesIgnoringSafeArea(.all)
                            
                            AsyncImage(url: url) { image in
                                image.resizable().scaledToFit()
                            } placeholder: {
                                ProgressView()
                            }
                            
                            VStack {
                                HStack {
                                    Spacer()
                                    Button(action: { fullscreenImage = nil }) {
                                        Image(systemName: "xmark.circle.fill")
                                            .font(.largeTitle)
                                            .foregroundColor(.white)
                                            .padding()
                                    }
                                }
                                Spacer()
                            }
                        }
                        .gesture(
                            DragGesture()
                                .onEnded { value in
                                    // Dismiss on vertical swipe or significant horizontal swipe
                                    if abs(value.translation.height) > 50 || abs(value.translation.width) > 50 {
                                        withAnimation {
                                            fullscreenImage = nil
                                        }
                                    }
                                }
                        )
                        .transition(.opacity)
                        .zIndex(100)
                    }
                }
            )
        }
    }
    
    private func loadAttachments() {
        Task {
            do {
                isLoading = true
                attachments = try await storageService.fetchAttachments(for: trip.id)
                isLoading = false
            } catch {
                print("Error fetching attachments: \(error)")
                isLoading = false
            }
        }
    }
    
    private func renameAttachment(_ attachment: StorageService.Attachment) {
        guard !newNameInput.isEmpty else { return }
        Task {
            do {
                try await storageService.renameAttachment(id: attachment.id, newName: newNameInput)
                loadAttachments() // Refresh to show new name
            } catch {
                print("Error renaming: \(error)")
            }
        }
    }
    
    private func uploadSelectedImages(_ items: [PhotosPickerItem]) {
        guard !items.isEmpty else { return }
        
        Task {
            isLoading = true
            
            // Loop through all selected items
            for item in items {
                if let data = try? await item.loadTransferable(type: Data.self),
                   let uiImage = UIImage(data: data) {
                    do {
                        try await storageService.uploadImage(uiImage, for: trip.id)
                    } catch {
                        print("Upload failed for item: \(error)")
                    }
                }
            }
            
            // Refresh list
            loadAttachments()
            
            // Reset selection to allow re-selecting same photos if needed
            selectedItems = []
            
            isLoading = false
        }
    }
}
