import SwiftUI

struct DuoTabView: View {
    @ObservedObject var store: TripStore
    @EnvironmentObject var chatService: ChatService
    @EnvironmentObject var theme: ThemeManager
    
    var body: some View {
        NavigationView {
            ZStack {
                // Background
                Color.black.edgesIgnoringSafeArea(.all)
                
                if store.trips.filter({ !$0.isArchived }).isEmpty {
                    // Empty State
                    VStack(spacing: 20) {
                        Image(systemName: "message.fill")
                            .font(.system(size: 60))
                            .foregroundColor(.gray.opacity(0.5))
                        
                        Text("No active chats")
                            .font(.title2).bold()
                            .foregroundColor(.white)
                        
                        Text("Join or create a trip to start chatting!")
                            .font(.subheadline)
                            .foregroundColor(.gray)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal)
                    }
                } else {
                    // Trip List
                    List {
                        ForEach(store.trips.filter { !$0.isArchived }) { trip in
                            NavigationLink(destination: ChatView(chatService: chatService, trip: trip)) {
                                HStack(spacing: 16) {
                                    // Avatar / Icon
                                    Circle()
                                        .fill(LinearGradient(colors: [.blue, .purple], startPoint: .topLeading, endPoint: .bottomTrailing))
                                        .frame(width: 50, height: 50)
                                        .overlay(
                                            Text(String(trip.destination.prefix(1)))
                                                .font(.title2).bold()
                                                .foregroundColor(.white)
                                        )
                                    
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(trip.destination)
                                            .font(.headline)
                                            .foregroundColor(.white)
                                        
                                        Text("Tap to open chat")
                                            .font(.caption)
                                            .foregroundColor(.gray)
                                    }
                                }
                                .padding(.vertical, 8)
                            }
                            .listRowBackground(Color.white.opacity(0.05))
                            .listRowSeparatorTint(Color.white.opacity(0.2))
                        }
                    }
                    .listStyle(.plain)
                }
            }
            .navigationTitle("Duo Chat")
            .navigationBarTitleDisplayMode(.large)
        }
    }
}
