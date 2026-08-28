import Foundation
import AppKit
import ApplicationServices
import Combine

/// Manages macOS Accessibility API permissions required for window sizing.
public final class PermissionsManager: ObservableObject {
    public static let shared = PermissionsManager()
    
    @Published public private(set) var hasAccessibilityPermission: Bool = false
    
    private var timer: Timer?
    private var lastPromptTime: Date?
    
    private init() {
        _ = checkPermission()
        startPollingIfNecessary()
    }
    
    deinit {
        timer?.invalidate()
    }
    
    /// Checks current Accessibility permission state by querying the live TCC daemon.
    @discardableResult
    public func checkPermission() -> Bool {
        // Query live TCC status without triggering a prompt
        let options: NSDictionary = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: false]
        let isTrusted = AXIsProcessTrustedWithOptions(options)
        
        DispatchQueue.main.async {
            if self.hasAccessibilityPermission != isTrusted {
                self.hasAccessibilityPermission = isTrusted
            }
        }
        
        if !isTrusted {
            startPollingIfNecessary()
        } else {
            stopPolling()
        }
        
        return isTrusted
    }
    
    /// Prompts system dialog requesting Accessibility permission (rate-limited).
    public func promptForPermission(force: Bool = false) {
        if !force, let last = lastPromptTime, Date().timeIntervalSince(last) < 5.0 {
            // Rate limit to avoid stealing window focus repeatedly
            return
        }
        
        lastPromptTime = Date()
        let options: NSDictionary = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true]
        let isTrusted = AXIsProcessTrustedWithOptions(options)
        
        DispatchQueue.main.async {
            self.hasAccessibilityPermission = isTrusted
        }
        
        startPollingIfNecessary()
    }
    
    /// Directly opens macOS System Settings to Privacy & Security -> Accessibility.
    public func openAccessibilitySettings() {
        // Try modern URL first
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
            NSWorkspace.shared.open(url)
        }
        startPollingIfNecessary()
    }
    
    /// Starts polling when permission is missing to update UI reactively once granted.
    public func startPollingIfNecessary() {
        guard !hasAccessibilityPermission else {
            stopPolling()
            return
        }
        
        if timer == nil {
            timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
                guard let self = self else { return }
                let options: NSDictionary = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: false]
                let isTrusted = AXIsProcessTrustedWithOptions(options)
                
                DispatchQueue.main.async {
                    if self.hasAccessibilityPermission != isTrusted {
                        self.hasAccessibilityPermission = isTrusted
                    }
                }
                
                if isTrusted {
                    self.stopPolling()
                }
            }
        }
    }
    
    private func stopPolling() {
        timer?.invalidate()
        timer = nil
    }
}
