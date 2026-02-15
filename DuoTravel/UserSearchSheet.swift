import SwiftUI

struct UserSearchSheet: View {
    @ObservedObject var friendService: FriendService
    @EnvironmentObject var theme: ThemeManager
    @Environment(\.dismiss) var dismiss
    
    @State private var searchQuery: String = ""
    @State private var searchTask: Task<Void, Never>?
    
    var body: some View {
        NavigationView {
            ZStack {
                Color.black.edgesIgnoringSafeArea(.all)
                
                VStack(spacing: 20) {
                    // Search Field
                    HStack {
                        Image(systemName: "magnifyingglass")
                            .foregroundColor(.gray)
                        
                        TextField("Search by username...", text: $searchQuery)
                            .foregroundColor(.white)
                            .autocapitalization(.none)
                            .disableAutocorrection(true)
                            .onChange(of: searchQuery) { _, newValue in
                                searchTask?.cancel()
                                searchTask = Task {
                                    try? await Task.sleep(nanoseconds: 300_000_000)
                                    guard !Task.isCancelled else { return }
                                    await friendService.searchUsers(query: newValue)
                                }
                            }
                        
                        if !searchQuery.isEmpty {
                            Button(action: { searchQuery = "" }) {
                                Image(systemName: "xmark.circle.fill")
                                    .foregroundColor(.gray)
                            }
                        }
                    }
                    .padding()
                    .background(Color.white.opacity(0.1))
                    .cornerRadius(12)
                    .padding(.horizontal)
                    
                    if friendService.isLoading {
                        Spacer()
                        ProgressView()
                            .progressViewStyle(CircularProgressViewStyle(tint: .white))
                        Spacer()
                    } else if searchQuery.isEmpty {
                        Spacer()
                        VStack(spacing: 12) {
                            Image(systemName: "person.2.fill")
                                .font(.system(size: 50))
                                .foregroundColor(.gray)
                            Text("Find your travel companions")
                                .font(.headline)
                                .foregroundColor(.white)
                            Text("Search by username to add friends")
                                .font(.caption)
                                .foregroundColor(.gray)
                        }
                        Spacer()
                    } else if friendService.searchResults.isEmpty {
                        Spacer()
                        VStack(spacing: 12) {
                            Image(systemName: "person.slash.fill")
                                .font(.system(size: 50))
                                .foregroundColor(.gray)
                            Text("No users found")
                                .font(.headline)
                                .foregroundColor(.white)
                            Text("Try a different search term")
                                .font(.caption)
                                .foregroundColor(.gray)
                        }
                        Spacer()
                    } else {
                        ScrollView {
                            LazyVStack(spacing: 12) {
                                ForEach(friendService.searchResults) { user in
                                    UserSearchRow(user: user, friendService: friendService, theme: theme)
                                }
                            }
                            .padding(.horizontal)
                        }
                    }
                    
                    if let error = friendService.errorMessage {
                        Text(error)
                            .font(.caption)
                            .foregroundColor(.red)
                            .padding()
                    }
                }
                .padding(.top)
            }
            .navigationTitle("Find Friends")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") { dismiss() }
                        .foregroundColor(theme.getAccentColor())
                }
            }
        }
    }
}

struct UserSearchRow: View {
    let user: UserSearchResult
    @ObservedObject var friendService: FriendService
    let theme: ThemeManager
    
    @State private var isAdding = false
    @State private var didAdd = false
    
    var body: some View {
        HStack(spacing: 12) {
            Circle()
                .fill(theme.getAccentColor().opacity(0.3))
                .frame(width: 50, height: 50)
                .overlay(
                    Text(String(user.username.prefix(1)).uppercased())
                        .font(.title2).bold()
                        .foregroundColor(theme.getAccentColor())
                )
            
            Text(user.username)
                .font(.headline)
                .foregroundColor(.white)
            
            Spacer()
            
            if didAdd {
                Image(systemName: "checkmark.circle.fill")
                    .font(.title2)
                    .foregroundColor(.green)
            } else {
                Button(action: {
                    Task {
                        isAdding = true
                        let success = await friendService.addFriend(userId: user.id)
                        isAdding = false
                        if success { didAdd = true }
                    }
                }) {
                    if isAdding {
                        ProgressView()
                            .progressViewStyle(CircularProgressViewStyle(tint: .white))
                            .frame(width: 32, height: 32)
                    } else {
                        Image(systemName: "plus.circle.fill")
                            .font(.title2)
                            .foregroundColor(theme.getAccentColor())
                    }
                }
                .disabled(isAdding)
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(.ultraThinMaterial)
                .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.white.opacity(0.1), lineWidth: 1))
        )
    }
}
