import Foundation
import AppKit
import ApplicationServices
import Combine

/// Manages macOS Accessibility API permissions required for window sizing.
public final class PermissionsManager: ObservableObject {
    public static let shared = PermissionsManager()
    
    @Published public private(set) var hasAccessibilityPermission: Bool = false
    
    private var timer: Timer?
    
    private init() {
        checkPermission()
        startPollingIfNecessary()
    }
    
    deinit {
        timer?.invalidate()
    }
    
    /// Checks current Accessibility permission state.
    @discardableResult
    public func checkPermission() -> Bool {
        let isTrusted = AXIsProcessTrusted()
        DispatchQueue.main.async {
            self.hasAccessibilityPermission = isTrusted
        }
        return isTrusted
    }
    
    /// Prompts system dialog requesting Accessibility permission.
    public func promptForPermission() {
        let options: NSDictionary = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true]
        let isTrusted = AXIsProcessTrustedWithOptions(options)
        DispatchQueue.main.async {
            self.hasAccessibilityPermission = isTrusted
        }
        startPollingIfNecessary()
    }
    
    /// Directly opens macOS System Settings to Privacy & Security -> Accessibility.
    public func openAccessibilitySettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
            NSWorkspace.shared.open(url)
        }
        startPollingIfNecessary()
    }
    
    /// Starts polling when permission is missing to update UI reactively once granted.
    public func startPollingIfNecessary() {
        guard !hasAccessibilityPermission else {
            timer?.invalidate()
            timer = nil
            return
        }
        
        if timer == nil {
            timer = Timer.scheduledTimer(withTimeInterval: 1.5, repeats: true) { [weak self] _ in
                guard let self = self else { return }
                if self.checkPermission() {
                    self.timer?.invalidate()
                    self.timer = nil
                }
            }
        }
    }
}
