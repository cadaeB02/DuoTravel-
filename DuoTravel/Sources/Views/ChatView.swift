import SwiftUI
import Supabase
import Foundation

// MARK: - Chat UI
struct ChatView: View {
    @ObservedObject var chatService: ChatService
    @EnvironmentObject var theme: ThemeManager
    let trip: Trip
    @Environment(\.dismiss) var dismiss
    
    @State private var messageText: String = ""
    @State private var scrollProxy: ScrollViewProxy? = nil
    @State private var members: [TripMember] = []
    @StateObject private var tripService = TripService() // To fetch members
    
    var messages: [Message] {
        return chatService.messagesByTrip[trip.id] ?? []
    }
    
    var body: some View {
        ZStack {
            // Premium Dynamic Background
            MeshGradientView(color1: .black, color2: theme.getAccentColor().opacity(0.3))
                .edgesIgnoringSafeArea(.all)
            
            VStack(spacing: 0) {
                // HEADER
                HStack(spacing: 16) {
                    Button(action: { dismiss() }) {
                        Image(systemName: "chevron.left")
                            .font(.title3).bold()
                            .foregroundColor(.white)
                            .padding(12)
                            .background(.ultraThinMaterial)
                            .clipShape(Circle())
                    }
                    
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Trip Chat")
                            .font(.headline)
                            .foregroundColor(.white)
                        
                        // Member Avatars
                        if !members.isEmpty {
                            HStack(spacing: -10) {
                                ForEach(members.prefix(3)) { member in
                                    Circle()
                                        .fill(member.memberColor.map { Color(hex: $0) } ?? .gray)
                                        .frame(width: 24, height: 24)
                                        .overlay(Circle().stroke(Color.black, lineWidth: 2))
                                }
                                if members.count > 3 {
                                    Text("+\(members.count - 3)")
                                        .font(.caption2)
                                        .foregroundColor(.gray)
                                        .padding(.leading, 12)
                                }
                            }
                        } else {
                            Text(trip.destination)
                                .font(.caption)
                                .bold()
                                .foregroundColor(theme.getAccentColor())
                        }
                    }
                    
                    Spacer()
                    
                    if chatService.isLoading {
                        ProgressView().tint(.white)
                    }
                }
                .padding(.horizontal)
                .padding(.vertical, 12)
                .background(.ultraThinMaterial)
                
                // MESSAGES LIST
                ScrollViewReader { proxy in
                    ScrollView {
                        VStack(spacing: 16) {
                            if messages.isEmpty && !chatService.isLoading {
                                Spacer(minLength: 100)
                                VStack(spacing: 16) {
                                    ZStack {
                                        Circle()
                                            .fill(theme.getAccentColor().opacity(0.1))
                                            .frame(width: 100, height: 100)
                                        
                                        Image(systemName: "bubble.left.and.bubble.right.fill")
                                            .font(.system(size: 40))
                                            .foregroundColor(theme.getAccentColor())
                                    }
                                    
                                    VStack(spacing: 8) {
                                        Text("No messages yet")
                                            .font(.headline).foregroundColor(.white)
                                        Text("Start planning your adventure to\n\(trip.destination) with your partner!")
                                            .font(.caption)
                                            .multilineTextAlignment(.center)
                                            .foregroundColor(.white.opacity(0.5))
                                    }
                                }
                                .padding(.top, 60)
                            }
                            
                            ForEach(messages) { message in
                                MessageBubble(message: message)
                                    .id(message.id)
                            }
                        }
                        .padding()
                    }
                    .onAppear {
                        scrollProxy = proxy
                        scrollToLatest()
                    }
                    .onChange(of: messages.count) { _, _ in
                        withAnimation { scrollToLatest() }
                    }
                }
                
                // INPUT AREA
                HStack(spacing: 12) {
                    TextField("Message...", text: $messageText)
                        .font(.body)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 12)
                        .background(.ultraThinMaterial)
                        .cornerRadius(24)
                        .foregroundColor(.white)
                        .overlay(
                            RoundedRectangle(cornerRadius: 24)
                                .stroke(Color.white.opacity(0.1), lineWidth: 1)
                        )
                    
                    Button(action: sendMessage) {
                        Image(systemName: "paperplane.fill")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundColor(.white)
                            .padding(14)
                            .background(
                                LinearGradient(
                                    colors: [theme.getAccentColor(), theme.getAccentColor().opacity(0.7)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .clipShape(Circle())
                            .shadow(color: theme.getAccentColor().opacity(0.4), radius: 8, x: 0, y: 4)
                    }
                    .disabled(messageText.trimmingCharacters(in: .whitespaces).isEmpty)
                }
                .padding(.horizontal)
                .padding(.vertical, 16)
                .background(.ultraThinMaterial)
            }
        }
        .onAppear {
            theme.shouldHideTabBar = true // Hide the pesky plus button
            Task { 
                await chatService.fetchMessages(for: trip.id)
                // Fetch members
                if let fetchedMembers = try? await tripService.fetchTripMembers(for: trip.id) {
                    members = fetchedMembers
                }
            }
        }
        .onDisappear {
            theme.shouldHideTabBar = false // Show it again when leaving
        }
        .navigationBarHidden(true) // Fix double back button
    }
    
    private func sendMessage() {
        let content = messageText
        messageText = ""
        Task { _ = await chatService.sendMessage(tripId: trip.id, content: content) }
    }
    
    private func scrollToLatest() {
        if let lastId = messages.last?.id {
            scrollProxy?.scrollTo(lastId, anchor: .bottom)
        }
    }
}

// MARK: - Message Bubble
struct MessageBubble: View {
    let message: Message
    @EnvironmentObject var theme: ThemeManager
    
    var body: some View {
        HStack {
            if message.messageType == .system {
                Spacer()
                Text(message.content)
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.4))
                    .padding(.vertical, 8)
                    .padding(.horizontal, 24)
                    .background(Color.white.opacity(0.05))
                    .clipShape(Capsule())
                Spacer()
            } else {
                if message.isFromMe { Spacer() }
                
                VStack(alignment: message.isFromMe ? .trailing : .leading, spacing: 4) {
                    Text(message.content)
                        .font(.body)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .background(
                            message.isFromMe 
                            ? theme.getAccentColor().opacity(0.8)
                            : Color.white.opacity(0.1)
                        )
                        .foregroundColor(.white)
                        .cornerRadius(20, corners: message.isFromMe ? [.topLeft, .topRight, .bottomLeft] : [.topLeft, .topRight, .bottomRight])
                    
                    Text(formatTimestamp(message.createdAt))
                        .font(.system(size: 10, weight: .medium))
                        .foregroundColor(.white.opacity(0.4))
                        .padding(.horizontal, 4)
                }
                
                if !message.isFromMe { Spacer() }
            }
        }
    }
    
    private func formatTimestamp(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }
}

// Helper to round specific corners
extension View {
    func cornerRadius(_ radius: CGFloat, corners: UIRectCorner) -> some View {
        clipShape(RoundedCorner(radius: radius, corners: corners))
    }
}

struct RoundedCorner: Shape {
    var radius: CGFloat = .infinity
    var corners: UIRectCorner = .allCorners

    func path(in rect: CGRect) -> Path {
        let path = UIBezierPath(roundedRect: rect, byRoundingCorners: corners, cornerRadii: CGSize(width: radius, height: radius))
        return Path(path.cgPath)
    }
}
