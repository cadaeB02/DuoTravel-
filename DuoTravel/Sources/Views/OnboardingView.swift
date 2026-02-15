import SwiftUI
import Supabase

struct OnboardingView: View {
    @EnvironmentObject var auth: AuthManager
    @AppStorage("userName") var userName: String = "Traveler"
    
    var showDevMenu: () -> Void
    
    @State private var isLoginMode: Bool = true
    @State private var nameInput: String = ""
    @State private var emailInput: String = ""
    @State private var passwordInput: String = ""
    @State private var confirmPassword: String = ""
    
    @State private var isLoading: Bool = false
    @State private var errorMessage: String?
    @State private var successMessage: String?
    
    @EnvironmentObject var theme: ThemeManager
    @FocusState private var focusedField: Field?
    
    enum Field {
        case name, email, password, confirmPassword
    }
    
    var body: some View {
        ZStack {
            // 1. DEEP DARK MODE BACKGROUND
            Color.black.edgesIgnoringSafeArea(.all)
            
            // Subtle mesh gradient for depth, but darker for higher contrast
            MeshGradientView(color1: .black, color2: theme.getAccentColor().opacity(0.2))
                .edgesIgnoringSafeArea(.all)
                .overlay(Color.black.opacity(0.4))
            
            ScrollView(showsIndicators: false) {
                VStack(spacing: 40) {
                    Spacer().frame(height: 60)
                    
                    // 2. BRANDING WITH 3D REFRACTION
                    VStack(spacing: 20) {
                        ZStack {
                            // Premium 3D Liquid Glass Backing
                            PremiumLiquidGlass(cornerRadius: 35)
                                .frame(width: 110, height: 110)
                            
                            Image(systemName: "paperplane.fill")
                                .font(.system(size: 44))
                                .foregroundColor(theme.getAccentColor())
                                .shadow(color: theme.getAccentColor().opacity(0.8), radius: 15)
                        }
                        
                        VStack(spacing: 8) {
                            Text("DuoTravel")
                                .font(.system(size: 40, weight: .black, design: .rounded))
                                .foregroundColor(.white)
                                .tracking(1)
                            
                            Text("Premium collaborative planning.")
                                .font(.system(size: 16, weight: .medium, design: .rounded))
                                .foregroundColor(.white.opacity(0.5))
                        }
                    }
                    
                    // 3. SEGMENTED MODE SWITCHER
                    Picker("Mode", selection: $isLoginMode) {
                        Text("Log In").tag(true)
                        Text("Sign Up").tag(false)
                    }
                    .pickerStyle(.segmented)
                    .padding(.horizontal, 40)
                    .onChange(of: isLoginMode) { _, _ in
                        errorMessage = nil
                        successMessage = nil
                        withAnimation {
                            focusedField = nil
                        }
                    }
                    
                    // 4. HIGH-CONTRAST NEON FORM
                    VStack(spacing: 18) {
                        if !isLoginMode {
                            AuthTextField(title: "Display Name", text: $nameInput, icon: "person.fill", isFocused: focusedField == .name)
                                .focused($focusedField, equals: .name)
                        }
                        
                        AuthTextField(title: "Email Address", text: $emailInput, icon: "envelope.fill", isFocused: focusedField == .email)
                            .keyboardType(.emailAddress)
                            .autocapitalization(.none)
                            .focused($focusedField, equals: .email)
                        
                        AuthSecureField(title: "Password", text: $passwordInput, icon: "lock.fill", isFocused: focusedField == .password)
                            .focused($focusedField, equals: .password)
                        
                        if !isLoginMode {
                            AuthSecureField(title: "Confirm Password", text: $confirmPassword, icon: "lock.shield.fill", isFocused: focusedField == .confirmPassword)
                                .focused($focusedField, equals: .confirmPassword)
                        }
                        
                        // Error/Success Messages
                        if let error = errorMessage {
                            Label(error, systemImage: "exclamationmark.triangle.fill")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundColor(.red)
                                .padding(.top, 4)
                        }
                        
                        if let success = successMessage {
                            Label(success, systemImage: "checkmark.circle.fill")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundColor(.green)
                                .padding(.top, 4)
                        }
                    }
                    .padding(.horizontal, 40)
                    
                    // 5. ACTION BUTTON
                    Button(action: performAuth) {
                        HStack(spacing: 12) {
                            if isLoading {
                                ProgressView()
                                    .progressViewStyle(CircularProgressViewStyle(tint: .white))
                            } else {
                                Text(isLoginMode ? "Sign In" : "Register Account")
                                    .font(.system(size: 18, weight: .bold, design: .rounded))
                            }
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: 60)
                    }
                    .buttonStyle(GlassButtonStyle(color: theme.getAccentColor()))
                    .disabled(isLoading || !canSubmit)
                    .padding(.horizontal, 40)
                    .shadow(color: canSubmit ? theme.getAccentColor().opacity(0.3) : .clear, radius: 20, y: 10)
                    
                    Spacer()
                }
            }
        }
        .onTapGesture {
            focusedField = nil
        }
        .onTapGesture(count: 3) {
            showDevMenu()
        }
    }
    
    private var canSubmit: Bool {
        if isLoginMode {
            return !emailInput.isEmpty && !passwordInput.isEmpty
        } else {
            return !nameInput.isEmpty && !emailInput.isEmpty && !passwordInput.isEmpty && passwordInput == confirmPassword
        }
    }
    
    private func performAuth() {
        guard canSubmit else { return }
        
        isLoading = true
        errorMessage = nil
        successMessage = nil
        
        Task {
            do {
                if isLoginMode {
                    try await SupabaseManager.client.auth.signIn(email: emailInput, password: passwordInput)
                } else {
                    let response = try await SupabaseManager.client.auth.signUp(
                        email: emailInput,
                        password: passwordInput,
                        data: ["display_name": .string(nameInput)]
                    )
                    
                    let userId = response.user.id
                    try await SupabaseManager.client
                        .from("profiles")
                        .insert(["id": userId.uuidString, "username": nameInput])
                        .execute()
                    
                    await MainActor.run {
                        userName = nameInput
                        successMessage = "Welcome aboard! Please sign in."
                        isLoginMode = true
                        passwordInput = ""
                        confirmPassword = ""
                        isLoading = false
                    }
                }
            } catch {
                await MainActor.run {
                    errorMessage = error.localizedDescription
                    isLoading = false
                }
            }
        }
    }
}

// MARK: - NEON UI COMPONENTS

struct AuthTextField: View {
    @EnvironmentObject var theme: ThemeManager
    let title: String
    @Binding var text: String
    let icon: String
    var isFocused: Bool
    
    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .foregroundColor(isFocused ? theme.getAccentColor() : .white.opacity(0.2))
                .font(.system(size: 18, weight: .medium))
                .frame(width: 24)
                .animation(.spring(), value: isFocused)
            
            TextField("", text: $text, prompt: Text(title).foregroundColor(.white.opacity(0.2)))
                .foregroundColor(.white)
                .font(.system(size: 16, weight: .medium, design: .rounded))
        }
        .padding(.horizontal, 20)
        .frame(height: 60)
        .background(
            ZStack {
                // High Contrast Base
                RoundedRectangle(cornerRadius: 18)
                    .fill(Color.white.opacity(isFocused ? 0.08 : 0.04))
                
                // Neon Glow Border
                RoundedRectangle(cornerRadius: 18)
                    .stroke(
                        isFocused ? theme.getAccentColor() : Color.white.opacity(0.1),
                        lineWidth: isFocused ? 2 : 1
                    )
                    .shadow(color: isFocused ? theme.getAccentColor().opacity(0.5) : .clear, radius: 8)
            }
        )
        .animation(.spring(response: 0.3, dampingFraction: 0.7), value: isFocused)
    }
}

struct AuthSecureField: View {
    @EnvironmentObject var theme: ThemeManager
    let title: String
    @Binding var text: String
    let icon: String
    var isFocused: Bool
    
    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .foregroundColor(isFocused ? theme.getAccentColor() : .white.opacity(0.2))
                .font(.system(size: 18, weight: .medium))
                .frame(width: 24)
                .animation(.spring(), value: isFocused)
            
            SecureField("", text: $text, prompt: Text(title).foregroundColor(.white.opacity(0.2)))
                .foregroundColor(.white)
                .font(.system(size: 16, weight: .medium, design: .rounded))
        }
        .padding(.horizontal, 20)
        .frame(height: 60)
        .background(
            ZStack {
                // High Contrast Base
                RoundedRectangle(cornerRadius: 18)
                    .fill(Color.white.opacity(isFocused ? 0.08 : 0.04))
                
                // Neon Glow Border
                RoundedRectangle(cornerRadius: 18)
                    .stroke(
                        isFocused ? theme.getAccentColor() : Color.white.opacity(0.1),
                        lineWidth: isFocused ? 2 : 1
                    )
                    .shadow(color: isFocused ? theme.getAccentColor().opacity(0.5) : .clear, radius: 8)
            }
        )
        .animation(.spring(response: 0.3, dampingFraction: 0.7), value: isFocused)
    }
}
