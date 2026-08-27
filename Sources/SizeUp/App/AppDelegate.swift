import AppKit

public final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusBarController: StatusBarController?
    
    public func applicationDidFinishLaunching(_ notification: Notification) {
        // Ensure app runs as an agent / accessory (doesn't steal focus on launch, stays in menu bar)
        NSApp.setActivationPolicy(.accessory)
        
        // Initialize Status Bar controller
        statusBarController = StatusBarController()
        
        // Register global Carbon hotkeys
        HotKeyManager.shared.registerAll()
        
        // Check Accessibility permissions on startup
        if !PermissionsManager.shared.checkPermission() {
            PermissionsManager.shared.promptForPermission()
        }
        
        // Check Launch at Login status
        LaunchAtLoginManager.shared.refreshStatus()
    }
    
    public func applicationWillTerminate(_ notification: Notification) {
        HotKeyManager.shared.unregisterAll()
    }
}
