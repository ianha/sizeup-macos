import Foundation
import AppKit
import ApplicationServices

/// Actions supported by the window manager.
public enum WindowAction: String, CaseIterable, Identifiable {
    case fullscreen = "Fullscreen"
    case center50 = "Center 50%"
    case leftHalf = "Left Half"
    case rightHalf = "Right Half"
    case bottomHalf = "Bottom Half"
    case topHalf = "Top Half"
    case moveScreenLeft = "Move to Screen Left"
    case moveScreenRight = "Move to Screen Right"
    
    public var id: String { rawValue }
    
    public var defaultShortcutDisplay: String {
        switch self {
        case .fullscreen: return "⌃⌥⌘M"
        case .center50: return "⌃⌥⌘C"
        case .leftHalf: return "⌃⌥⌘←"
        case .rightHalf: return "⌃⌥⌘→"
        case .bottomHalf: return "⌃⌥⌘↓"
        case .topHalf: return "⌃⌥⌘↑"
        case .moveScreenLeft: return "⌃⌥←"
        case .moveScreenRight: return "⌃⌥→"
        }
    }
}

/// Core engine for positioning and resizing windows using the macOS Accessibility API.
public final class WindowManager {
    public static let shared = WindowManager()
    
    private init() {}
    
    /// Executes a window action on the currently focused/active window.
    @discardableResult
    public func performAction(_ action: WindowAction) -> Bool {
        guard PermissionsManager.shared.checkPermission() else {
            // If permission is genuinely missing, do not aggressively steal focus on every keypress
            PermissionsManager.shared.startPollingIfNecessary()
            return false
        }
        
        guard let windowElement = getFocusedWindowElement() else {
            return false
        }
        
        guard let currentFrame = getWindowFrame(windowElement: windowElement) else {
            return false
        }
        
        let screens = NSScreen.screens
        guard !screens.isEmpty, let primaryScreen = screens.first else {
            return false
        }
        
        let primaryHeight = primaryScreen.frame.height
        guard let currentScreen = ScreenGeometry.findScreen(for: currentFrame, screens: screens, primaryScreenHeight: primaryHeight) else {
            return false
        }
        
        let currentScreenVisibleAX = ScreenGeometry.visibleFrameInAccessibility(for: currentScreen, primaryScreenHeight: primaryHeight)
        
        var targetRect: CGRect
        
        switch action {
        case .fullscreen:
            targetRect = ScreenGeometry.fullscreen(in: currentScreenVisibleAX)
            
        case .center50:
            targetRect = ScreenGeometry.center50Percent(in: currentScreenVisibleAX)
            
        case .leftHalf:
            targetRect = ScreenGeometry.leftHalf(in: currentScreenVisibleAX)
            
        case .rightHalf:
            targetRect = ScreenGeometry.rightHalf(in: currentScreenVisibleAX)
            
        case .bottomHalf:
            targetRect = ScreenGeometry.bottomHalf(in: currentScreenVisibleAX)
            
        case .topHalf:
            targetRect = ScreenGeometry.topHalf(in: currentScreenVisibleAX)
            
        case .moveScreenLeft:
            if screens.count > 1, let targetScreen = ScreenGeometry.screenLeft(of: currentScreen, screens: screens) {
                let targetScreenVisibleAX = ScreenGeometry.visibleFrameInAccessibility(for: targetScreen, primaryScreenHeight: primaryHeight)
                targetRect = ScreenGeometry.moveToScreen(
                    windowRect: currentFrame,
                    currentScreenRect: currentScreenVisibleAX,
                    targetScreenRect: targetScreenVisibleAX
                )
            } else {
                // If only 1 screen, center within current screen
                targetRect = ScreenGeometry.center50Percent(in: currentScreenVisibleAX)
            }
            
        case .moveScreenRight:
            if screens.count > 1, let targetScreen = ScreenGeometry.screenRight(of: currentScreen, screens: screens) {
                let targetScreenVisibleAX = ScreenGeometry.visibleFrameInAccessibility(for: targetScreen, primaryScreenHeight: primaryHeight)
                targetRect = ScreenGeometry.moveToScreen(
                    windowRect: currentFrame,
                    currentScreenRect: currentScreenVisibleAX,
                    targetScreenRect: targetScreenVisibleAX
                )
            } else {
                // If only 1 screen, center within current screen
                targetRect = ScreenGeometry.center50Percent(in: currentScreenVisibleAX)
            }
        }
        
        return setWindowFrame(windowElement: windowElement, frame: targetRect)
    }
    
    // MARK: - Accessibility Window Helpers
    
    /// Retrieves the target application to resize windows for.
    private func getTargetApplication() -> NSRunningApplication? {
        let ownBundleID = Bundle.main.bundleIdentifier
        
        if let frontApp = NSWorkspace.shared.frontmostApplication,
           frontApp.bundleIdentifier != ownBundleID {
            return frontApp
        }
        
        // Fallback: find the first active regular application that isn't SizeUp
        let runningApps = NSWorkspace.shared.runningApplications
        for app in runningApps where app.activationPolicy == .regular && app.bundleIdentifier != ownBundleID {
            if app.isActive {
                return app
            }
        }
        
        return NSWorkspace.shared.frontmostApplication
    }
    
    /// Retrieves the focused AXUIElement window of the target application with multiple fallbacks.
    private func getFocusedWindowElement() -> AXUIElement? {
        guard let frontApp = getTargetApplication() else {
            return nil
        }
        
        let appPID = frontApp.processIdentifier
        let appElement = AXUIElementCreateApplication(appPID)
        
        // Fallback 1: Query focused window attribute
        var focusedWindowValue: AnyObject?
        let result = AXUIElementCopyAttributeValue(appElement, kAXFocusedWindowAttribute as CFString, &focusedWindowValue)
        if result == .success, let val = focusedWindowValue {
            return (val as! AXUIElement)
        }
        
        // Fallback 2: Query main window attribute
        var mainWindowValue: AnyObject?
        let mainResult = AXUIElementCopyAttributeValue(appElement, kAXMainWindowAttribute as CFString, &mainWindowValue)
        if mainResult == .success, let val = mainWindowValue {
            return (val as! AXUIElement)
        }
        
        // Fallback 3: Query all windows and pick the first valid one
        var windowsValue: AnyObject?
        let windowsResult = AXUIElementCopyAttributeValue(appElement, kAXWindowsAttribute as CFString, &windowsValue)
        if windowsResult == .success, let windows = windowsValue as? [AXUIElement] {
            for win in windows {
                if let frame = getWindowFrame(windowElement: win), frame.width > 50, frame.height > 50 {
                    return win
                }
            }
        }
        
        // Fallback 4: Query focused UI element and ascend to its parent window
        var focusedElementValue: AnyObject?
        let elemResult = AXUIElementCopyAttributeValue(appElement, kAXFocusedUIElementAttribute as CFString, &focusedElementValue)
        if elemResult == .success, let focusedElem = focusedElementValue {
            var currentElem: AXUIElement = (focusedElem as! AXUIElement)
            for _ in 0..<10 {
                var roleValue: AnyObject?
                if AXUIElementCopyAttributeValue(currentElem, kAXRoleAttribute as CFString, &roleValue) == .success,
                   let role = roleValue as? String, role == (kAXWindowRole as String) {
                    return currentElem
                }
                var parentValue: AnyObject?
                if AXUIElementCopyAttributeValue(currentElem, kAXParentAttribute as CFString, &parentValue) == .success,
                   let parent = parentValue {
                    currentElem = (parent as! AXUIElement)
                } else {
                    break
                }
            }
        }
        
        return nil
    }
    
    /// Retrieves the current frame (position and size) of a window AXUIElement in Accessibility coordinates.
    private func getWindowFrame(windowElement: AXUIElement) -> CGRect? {
        var positionValue: AnyObject?
        var sizeValue: AnyObject?
        
        let posResult = AXUIElementCopyAttributeValue(windowElement, kAXPositionAttribute as CFString, &positionValue)
        let sizeResult = AXUIElementCopyAttributeValue(windowElement, kAXSizeAttribute as CFString, &sizeValue)
        
        guard posResult == .success, sizeResult == .success,
              let posVal = positionValue, let sizeVal = sizeValue else {
            return nil
        }
        
        var position = CGPoint.zero
        var size = CGSize.zero
        
        guard AXValueGetValue(posVal as! AXValue, .cgPoint, &position),
              AXValueGetValue(sizeVal as! AXValue, .cgSize, &size) else {
            return nil
        }
        
        return CGRect(origin: position, size: size)
    }
    
    /// Sets the position and size of a window AXUIElement with immediate and deferred re-apply
    /// to handle macOS WindowServer asynchronous display migrations and DPI transitions.
    private func setWindowFrame(windowElement: AXUIElement, frame: CGRect) -> Bool {
        var pos = frame.origin
        var size = frame.size
        
        guard let posValue = AXValueCreate(.cgPoint, &pos),
              let sizeValue = AXValueCreate(.cgSize, &size) else {
            return false
        }
        
        // Pass 1: Set position, size, position
        AXUIElementSetAttributeValue(windowElement, kAXPositionAttribute as CFString, posValue)
        AXUIElementSetAttributeValue(windowElement, kAXSizeAttribute as CFString, sizeValue)
        AXUIElementSetAttributeValue(windowElement, kAXPositionAttribute as CFString, posValue)
        
        // Pass 2: Re-apply after 50ms to counteract macOS WindowServer asynchronous DPI/display resize adjustments
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
            var p = frame.origin
            var s = frame.size
            if let pv = AXValueCreate(.cgPoint, &p), let sv = AXValueCreate(.cgSize, &s) {
                AXUIElementSetAttributeValue(windowElement, kAXPositionAttribute as CFString, pv)
                AXUIElementSetAttributeValue(windowElement, kAXSizeAttribute as CFString, sv)
                AXUIElementSetAttributeValue(windowElement, kAXPositionAttribute as CFString, pv)
            }
        }
        
        return true
    }
}
