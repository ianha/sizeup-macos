import Foundation
import ServiceManagement
import Combine
import AppKit

/// Manages Launch at Startup functionality using Apple's modern SMAppService.
public final class LaunchAtLoginManager: ObservableObject {
    public static let shared = LaunchAtLoginManager()
    
    @Published public private(set) var isEnabled: Bool = false
    @Published public private(set) var requiresApproval: Bool = false
    
    private init() {
        refreshStatus()
    }
    
    /// Checks and updates the current launch-at-login status.
    public func refreshStatus() {
        if #available(macOS 13.0, *) {
            let status = SMAppService.mainApp.status
            DispatchQueue.main.async {
                self.isEnabled = (status == .enabled)
                self.requiresApproval = (status == .requiresApproval)
            }
        }
    }
    
    /// Enables or disables launch at login.
    public func setEnabled(_ enable: Bool) {
        if #available(macOS 13.0, *) {
            do {
                if enable {
                    if SMAppService.mainApp.status == .enabled {
                        self.isEnabled = true
                        return
                    }
                    try SMAppService.mainApp.register()
                } else {
                    if SMAppService.mainApp.status == .enabled {
                        try SMAppService.mainApp.unregister()
                    }
                }
            } catch {
                print("SizeUp: Error updating launch-at-login: \(error)")
            }
            refreshStatus()
        }
    }
    
    /// Opens the Login Items pane in macOS System Settings.
    public func openLoginItemsSettings() {
        if #available(macOS 13.0, *) {
            SMAppService.openSystemSettingsLoginItems()
        }
    }
}
