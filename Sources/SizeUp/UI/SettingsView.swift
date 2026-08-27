import SwiftUI
import AppKit

struct SettingsView: View {
    @ObservedObject var permissions = PermissionsManager.shared
    @ObservedObject var launchAtLogin = LaunchAtLoginManager.shared
    @State private var selectedTab: Int = 0
    
    var body: some View {
        TabView(selection: $selectedTab) {
            GeneralSettingsTab(permissions: permissions, launchAtLogin: launchAtLogin)
                .tabItem {
                    Label("General", systemImage: "gearshape")
                }
                .tag(0)
            
            ShortcutsSettingsTab()
                .tabItem {
                    Label("Shortcuts", systemImage: "keyboard")
                }
                .tag(1)
            
            DisplaysSettingsTab()
                .tabItem {
                    Label("Displays", systemImage: "display.2")
                }
                .tag(2)
            
            AboutSettingsTab()
                .tabItem {
                    Label("About", systemImage: "info.circle")
                }
                .tag(3)
        }
        .frame(width: 520, height: 440)
        .padding()
    }
}

// MARK: - General Tab

struct GeneralSettingsTab: View {
    @ObservedObject var permissions: PermissionsManager
    @ObservedObject var launchAtLogin: LaunchAtLoginManager
    
    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            GroupBox(label: Label("Startup & Background", systemImage: "bolt.fill")) {
                VStack(alignment: .leading, spacing: 12) {
                    Toggle(isOn: Binding(
                        get: { launchAtLogin.isEnabled },
                        set: { launchAtLogin.setEnabled($0) }
                    )) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Launch at Startup")
                                .fontWeight(.medium)
                            Text("Automatically start SizeUp when you log in to macOS")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                    .toggleStyle(.checkbox)
                    
                    if launchAtLogin.requiresApproval {
                        HStack {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundColor(.orange)
                            Text("Approval required in System Settings > Login Items")
                                .font(.caption)
                            Spacer()
                            Button("Open Settings") {
                                launchAtLogin.openLoginItemsSettings()
                            }
                            .controlSize(.small)
                        }
                        .padding(8)
                        .background(Color.orange.opacity(0.1))
                        .cornerRadius(6)
                    }
                }
                .padding(8)
            }
            
            GroupBox(label: Label("Accessibility Permissions", systemImage: "hand.raised.fill")) {
                VStack(alignment: .leading, spacing: 12) {
                    HStack(spacing: 12) {
                        Image(systemName: permissions.hasAccessibilityPermission ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                            .font(.system(size: 24))
                            .foregroundColor(permissions.hasAccessibilityPermission ? .green : .orange)
                        
                        VStack(alignment: .leading, spacing: 2) {
                            Text(permissions.hasAccessibilityPermission ? "Accessibility Permission Granted" : "Permission Required")
                                .fontWeight(.semibold)
                            Text(permissions.hasAccessibilityPermission
                                 ? "SizeUp has access to resize and position windows."
                                 : "macOS requires Accessibility permission so SizeUp can control window sizes.")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        
                        Spacer()
                        
                        if !permissions.hasAccessibilityPermission {
                            Button("Grant Permission") {
                                permissions.openAccessibilitySettings()
                            }
                            .buttonStyle(.borderedProminent)
                        }
                    }
                }
                .padding(8)
            }
            
            Spacer()
        }
        .padding(.top, 10)
    }
}

// MARK: - Shortcuts Tab

struct ShortcutsSettingsTab: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Global Keyboard Shortcuts")
                .font(.headline)
            
            Text("Use these keyboard combinations in any application to manage active windows:")
                .font(.caption)
                .foregroundColor(.secondary)
            
            ScrollView {
                VStack(spacing: 8) {
                    ForEach(HotKeyManager.shared.definitions) { def in
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(def.action.rawValue)
                                    .fontWeight(.medium)
                                Text(def.description)
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                            
                            Spacer()
                            
                            ShortcutBadge(keys: def.displayShortcut)
                            
                            Button(action: {
                                WindowManager.shared.performAction(def.action)
                            }) {
                                Image(systemName: "play.fill")
                                    .font(.system(size: 10))
                            }
                            .help("Test \(def.action.rawValue)")
                            .buttonStyle(.bordered)
                            .controlSize(.small)
                        }
                        .padding(8)
                        .background(Color(NSColor.controlBackgroundColor))
                        .cornerRadius(6)
                    }
                }
                .padding(.vertical, 4)
            }
        }
        .padding(.top, 6)
    }
}

struct ShortcutBadge: View {
    let keys: String
    
    var body: some View {
        Text(keys)
            .font(.system(size: 13, weight: .bold, design: .monospaced))
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(Color(NSColor.quaternaryLabelColor))
            .cornerRadius(5)
    }
}

// MARK: - Displays Tab

struct DisplaysSettingsTab: View {
    @State private var screens: [NSScreen] = NSScreen.screens
    
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Connected Displays (\(screens.count))")
                .font(.headline)
            
            ForEach(Array(screens.enumerated()), id: \.offset) { index, screen in
                GroupBox {
                    HStack {
                        Image(systemName: "display")
                            .font(.system(size: 28))
                            .foregroundColor(.accentColor)
                        
                        VStack(alignment: .leading, spacing: 3) {
                            HStack {
                                Text("Display \(index + 1)")
                                    .fontWeight(.bold)
                                if screen == NSScreen.main {
                                    Text("Primary")
                                        .font(.caption2)
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 2)
                                        .background(Color.accentColor.opacity(0.2))
                                        .cornerRadius(4)
                                }
                            }
                            Text("Resolution: \(Int(screen.frame.width)) × \(Int(screen.frame.height))")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            Text("Work Area: \(Int(screen.visibleFrame.width)) × \(Int(screen.visibleFrame.height))")
                                .font(.caption2)
                                .foregroundColor(.secondary)
                        }
                        Spacer()
                    }
                    .padding(6)
                }
            }
            
            GroupBox(label: Text("Multi-Monitor Window Moving")) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("• Press **⌃⌥←** to move active window to the screen on the left.")
                        .font(.caption)
                    Text("• Press **⌃⌥→** to move active window to the screen on the right.")
                        .font(.caption)
                    Text("• Windows preserve relative proportional size and position when moved.")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .padding(6)
            }
            
            Spacer()
        }
        .padding(.top, 6)
        .onAppear {
            screens = NSScreen.screens
        }
    }
}

// MARK: - About Tab

struct AboutSettingsTab: View {
    var body: some View {
        VStack(spacing: 16) {
            Spacer()
            
            Image(systemName: "macwindow.on.rectangle")
                .font(.system(size: 54))
                .foregroundColor(.accentColor)
            
            VStack(spacing: 4) {
                Text("SizeUp for macOS")
                    .font(.title2)
                    .fontWeight(.bold)
                
                Text("Version 1.0.0")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                
                Text("Native Apple Silicon (arm64)")
                    .font(.caption)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 2)
                    .background(Color.green.opacity(0.15))
                    .foregroundColor(.green)
                    .cornerRadius(4)
            }
            
            Text("High-performance, keyboard-driven window management utility for macOS.")
                .font(.caption)
                .multilineTextAlignment(.center)
                .foregroundColor(.secondary)
                .padding(.horizontal, 30)
            
            Spacer()
            
            HStack {
                Text("Runs at startup • Menu Bar Extra • Ultra-low memory")
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
            .padding(.bottom, 8)
        }
    }
}
