import AppKit
import SwiftUI

/// Controls the macOS Menu Bar extra and status menu.
public final class StatusBarController: NSObject, NSMenuDelegate {
    private var statusItem: NSStatusItem!
    private var menu: NSMenu!
    private var launchAtLoginMenuItem: NSMenuItem!
    private var permissionMenuItem: NSMenuItem?
    
    private var settingsWindowController: NSWindowController?
    
    public override init() {
        super.init()
        setupStatusItem()
    }
    
    private func setupStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        
        if let button = statusItem.button {
            if let image = NSImage(systemSymbolName: "macwindow.on.rectangle", accessibilityDescription: "SizeUp") {
                image.isTemplate = true
                button.image = image
            } else if let image = NSImage(systemSymbolName: "rectangle.split.2x1", accessibilityDescription: "SizeUp") {
                image.isTemplate = true
                button.image = image
            } else {
                button.title = "📐"
            }
            button.toolTip = "SizeUp - macOS Window Sizing"
        }
        
        buildMenu()
        statusItem.menu = menu
    }
    
    private func buildMenu() {
        menu = NSMenu()
        menu.delegate = self
        
        // App Title Item
        let titleItem = NSMenuItem(title: "SizeUp", action: nil, keyEquivalent: "")
        titleItem.attributedTitle = NSAttributedString(
            string: "SizeUp (Window Sizer)",
            attributes: [.font: NSFont.boldSystemFont(ofSize: 13)]
        )
        menu.addItem(titleItem)
        
        // Accessibility Permission Notice (if needed)
        let permItem = NSMenuItem(title: "⚠️ Grant Accessibility Permission...", action: #selector(openPermissionsSettings), keyEquivalent: "")
        permItem.target = self
        permItem.isHidden = PermissionsManager.shared.hasAccessibilityPermission
        self.permissionMenuItem = permItem
        menu.addItem(permItem)
        
        menu.addItem(NSMenuItem.separator())
        
        // Window Actions Section
        for def in HotKeyManager.shared.definitions {
            let item = NSMenuItem(title: def.action.rawValue, action: #selector(performWindowAction(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = def.action
            
            // Format shortcut subtitle / accessory
            let shortcutItem = NSMenuItem(title: "\(def.action.rawValue)  (\(def.displayShortcut))", action: #selector(performWindowAction(_:)), keyEquivalent: "")
            shortcutItem.target = self
            shortcutItem.representedObject = def.action
            menu.addItem(shortcutItem)
        }
        
        menu.addItem(NSMenuItem.separator())
        
        // Launch at Startup
        launchAtLoginMenuItem = NSMenuItem(title: "Launch at Startup", action: #selector(toggleLaunchAtLogin), keyEquivalent: "")
        launchAtLoginMenuItem.target = self
        launchAtLoginMenuItem.state = LaunchAtLoginManager.shared.isEnabled ? .on : .off
        menu.addItem(launchAtLoginMenuItem)
        
        // Settings
        let settingsItem = NSMenuItem(title: "Settings...", action: #selector(openSettings), keyEquivalent: ",")
        settingsItem.keyEquivalentModifierMask = .command
        settingsItem.target = self
        menu.addItem(settingsItem)
        
        menu.addItem(NSMenuItem.separator())
        
        // Quit
        let quitItem = NSMenuItem(title: "Quit SizeUp", action: #selector(quitApp), keyEquivalent: "q")
        quitItem.keyEquivalentModifierMask = .command
        quitItem.target = self
        menu.addItem(quitItem)
    }
    
    // MARK: - NSMenuDelegate
    
    public func menuWillOpen(_ menu: NSMenu) {
        LaunchAtLoginManager.shared.refreshStatus()
        launchAtLoginMenuItem.state = LaunchAtLoginManager.shared.isEnabled ? .on : .off
        
        let hasPerm = PermissionsManager.shared.checkPermission()
        permissionMenuItem?.isHidden = hasPerm
    }
    
    // MARK: - Actions
    
    @objc private func performWindowAction(_ sender: NSMenuItem) {
        guard let action = sender.representedObject as? WindowAction else { return }
        WindowManager.shared.performAction(action)
    }
    
    @objc private func toggleLaunchAtLogin() {
        let newState = !LaunchAtLoginManager.shared.isEnabled
        LaunchAtLoginManager.shared.setEnabled(newState)
        launchAtLoginMenuItem.state = newState ? .on : .off
    }
    
    @objc private func openPermissionsSettings() {
        PermissionsManager.shared.openAccessibilitySettings()
    }
    
    @objc public func openSettings() {
        NSApp.activate(ignoringOtherApps: true)
        
        if let controller = settingsWindowController, let window = controller.window {
            window.makeKeyAndOrderFront(nil)
            return
        }
        
        let settingsView = SettingsView()
        let hostingController = NSHostingController(rootView: settingsView)
        
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 520, height: 440),
            styleMask: [.titled, .closable, .miniaturizable],
            backing: .buffered,
            defer: false
        )
        window.center()
        window.title = "SizeUp Settings"
        window.contentViewController = hostingController
        window.isReleasedWhenClosed = false
        
        settingsWindowController = NSWindowController(window: window)
        window.makeKeyAndOrderFront(nil)
    }
    
    @objc private func quitApp() {
        NSApplication.shared.terminate(nil)
    }
}
