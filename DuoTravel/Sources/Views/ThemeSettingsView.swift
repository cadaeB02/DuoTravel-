import SwiftUI

struct ThemeSettingsView: View {
    @EnvironmentObject var theme: ThemeManager
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("App Theme")) {
                    Picker("Accent Color", selection: $theme.accentColorName) {
                        Text("Default Blue").tag("Blue")
                        Text("Money Green").tag("Green")
                        Text("Sunset Orange").tag("Orange")
                        Text("Hot Pink").tag("Pink")
                        Text("Royal Purple").tag("Purple")
                        Text("Fire Red").tag("Red")
                    }
                    
                    Picker("Glass Tint", selection: $theme.glassTintName) {
                        Text("Frosty White").tag("White")
                        Text("Dark Mode Black").tag("Black")
                        Text("Minty").tag("Green")
                        Text("Rose").tag("Pink")
                        Text("Ocean").tag("Blue")
                    }
                    
                    HStack {
                        Text("Glass Intensity")
                        Slider(value: $theme.glassOpacity, in: 0.0...0.5)
                    }
                }
                
                Section(header: Text("Preview")) {
                    ZStack {
                        Color.black
                        
                        VStack(spacing: 16) {
                            // Glass Preview
                            ZStack {
                                RoundedRectangle(cornerRadius: 16)
                                    .fill(.ultraThinMaterial)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 16)
                                            .fill(theme.getGlassColor())
                                    )
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 16)
                                            .stroke(theme.getAccentColor().opacity(0.3), lineWidth: 1)
                                    )
                                
                                VStack(spacing: 8) {
                                    Text("Glass Card")
                                        .font(.headline)
                                        .foregroundColor(.white)
                                    
                                    Button("Accent Button") {}
                                        .padding(.horizontal, 16)
                                        .padding(.vertical, 8)
                                        .background(theme.getAccentColor())
                                        .cornerRadius(8)
                                        .foregroundColor(.white)
                                }
                            }
                            .frame(height: 120)
                        }
                        .padding()
                    }
                    .frame(height: 160)
                    .listRowInsets(EdgeInsets())
                }
                
                Section {
                    Button(action: {
                        theme.accentColorName = "Blue"
                        theme.glassTintName = "White"
                        theme.glassOpacity = 0.0
                    }) {
                        HStack {
                            Image(systemName: "arrow.counterclockwise")
                            Text("Reset to Default")
                        }
                        .foregroundColor(.orange)
                    }
                }
            }
            .navigationTitle("Appearance")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
    }
}
