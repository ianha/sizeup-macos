import Foundation
import CoreGraphics
import AppKit

/// Mathematical operations and coordinate transformations for multi-display macOS window management.
public struct ScreenGeometry {
    
    /// Converts a rectangle from AppKit coordinates (Y-up, origin at bottom-left of primary screen)
    /// to Accessibility/Quartz coordinates (Y-down, origin at top-left of primary screen).
    public static func appKitToAccessibility(rect: CGRect, primaryScreenHeight: CGFloat) -> CGRect {
        let axY = primaryScreenHeight - (rect.origin.y + rect.size.height)
        return CGRect(x: rect.origin.x, y: axY, width: rect.size.width, height: rect.size.height)
    }
    
    /// Converts a rectangle from Accessibility/Quartz coordinates (Y-down, origin at top-left of primary screen)
    /// to AppKit coordinates (Y-up, origin at bottom-left of primary screen).
    public static func accessibilityToAppKit(rect: CGRect, primaryScreenHeight: CGFloat) -> CGRect {
        let appKitY = primaryScreenHeight - (rect.origin.y + rect.size.height)
        return CGRect(x: rect.origin.x, y: appKitY, width: rect.size.width, height: rect.size.height)
    }
    
    /// Returns the full visible work area (accounting for Dock and Menu Bar) in Accessibility coordinates.
    public static func visibleFrameInAccessibility(for screen: NSScreen, primaryScreenHeight: CGFloat) -> CGRect {
        return appKitToAccessibility(rect: screen.visibleFrame, primaryScreenHeight: primaryScreenHeight)
    }
    
    /// Calculates the rectangle for Fullscreen (fills the entire visible work area).
    public static func fullscreen(in screenRect: CGRect) -> CGRect {
        return screenRect
    }
    
    /// Calculates the rectangle for 50% reduced size centered on the screen.
    public static func center50Percent(in screenRect: CGRect) -> CGRect {
        let width = screenRect.width * 0.5
        let height = screenRect.height * 0.5
        let x = screenRect.origin.x + (screenRect.width - width) / 2.0
        let y = screenRect.origin.y + (screenRect.height - height) / 2.0
        return CGRect(x: x, y: y, width: width, height: height)
    }
    
    /// Calculates the rectangle for the left half of the screen.
    public static func leftHalf(in screenRect: CGRect) -> CGRect {
        let width = screenRect.width / 2.0
        let height = screenRect.height
        let x = screenRect.origin.x
        let y = screenRect.origin.y
        return CGRect(x: x, y: y, width: width, height: height)
    }
    
    /// Calculates the rectangle for the right half of the screen.
    public static func rightHalf(in screenRect: CGRect) -> CGRect {
        let width = screenRect.width / 2.0
        let height = screenRect.height
        let x = screenRect.origin.x + width
        let y = screenRect.origin.y
        return CGRect(x: x, y: y, width: width, height: height)
    }
    
    /// Calculates the rectangle for the bottom half of the screen (in AX coordinates where Y points down).
    public static func bottomHalf(in screenRect: CGRect) -> CGRect {
        let width = screenRect.width
        let height = screenRect.height / 2.0
        let x = screenRect.origin.x
        let y = screenRect.origin.y + height
        return CGRect(x: x, y: y, width: width, height: height)
    }
    
    /// Calculates the rectangle for the top half of the screen (in AX coordinates where Y points down).
    public static func topHalf(in screenRect: CGRect) -> CGRect {
        let width = screenRect.width
        let height = screenRect.height / 2.0
        let x = screenRect.origin.x
        let y = screenRect.origin.y
        return CGRect(x: x, y: y, width: width, height: height)
    }
    
    /// Calculates the new window rectangle when moving from `currentScreen` to `targetScreen`,
    /// maintaining proportional position and size.
    public static func moveToScreen(
        windowRect: CGRect,
        currentScreenRect: CGRect,
        targetScreenRect: CGRect
    ) -> CGRect {
        guard currentScreenRect.width > 0, currentScreenRect.height > 0 else {
            return targetScreenRect
        }
        
        let relX = (windowRect.origin.x - currentScreenRect.origin.x) / currentScreenRect.width
        let relY = (windowRect.origin.y - currentScreenRect.origin.y) / currentScreenRect.height
        let relW = windowRect.width / currentScreenRect.width
        let relH = windowRect.height / currentScreenRect.height
        
        var newW = targetScreenRect.width * relW
        var newH = targetScreenRect.height * relH
        
        // Ensure the window size does not exceed the target screen
        newW = min(newW, targetScreenRect.width)
        newH = min(newH, targetScreenRect.height)
        
        var newX = targetScreenRect.origin.x + targetScreenRect.width * relX
        var newY = targetScreenRect.origin.y + targetScreenRect.height * relY
        
        // Clamp position within target screen bounds if it overflows
        if newX + newW > targetScreenRect.maxX {
            newX = targetScreenRect.maxX - newW
        }
        if newX < targetScreenRect.minX {
            newX = targetScreenRect.minX
        }
        if newY + newH > targetScreenRect.maxY {
            newY = targetScreenRect.maxY - newH
        }
        if newY < targetScreenRect.minY {
            newY = targetScreenRect.minY
        }
        
        return CGRect(x: newX, y: newY, width: newW, height: newH)
    }
    
    /// Finds which screen contains the given window rectangle.
    /// Uses maximum intersection area, falling back to center point or primary screen.
    public static func findScreen(for windowRect: CGRect, screens: [NSScreen], primaryScreenHeight: CGFloat) -> NSScreen? {
        guard !screens.isEmpty else { return NSScreen.main }
        
        var bestScreen: NSScreen? = nil
        var maxIntersectionArea: CGFloat = 0.0
        
        for screen in screens {
            let screenAXRect = visibleFrameInAccessibility(for: screen, primaryScreenHeight: primaryScreenHeight)
            let intersection = windowRect.intersection(screenAXRect)
            if !intersection.isNull {
                let area = intersection.width * intersection.height
                if area > maxIntersectionArea {
                    maxIntersectionArea = area
                    bestScreen = screen
                }
            }
        }
        
        if let best = bestScreen {
            return best
        }
        
        // Check window center point
        let center = CGPoint(x: windowRect.midX, y: windowRect.midY)
        for screen in screens {
            let screenAXRect = visibleFrameInAccessibility(for: screen, primaryScreenHeight: primaryScreenHeight)
            if screenAXRect.contains(center) {
                return screen
            }
        }
        
        return NSScreen.main ?? screens.first
    }
    
    /// Sorts screens horizontally (left to right by AppKit frame origin X).
    public static func screensSortedHorizontally(_ screens: [NSScreen]) -> [NSScreen] {
        return screens.sorted { $0.frame.origin.x < $1.frame.origin.x }
    }
    
    /// Finds the screen to the left of the current screen in horizontal arrangement.
    public static func screenLeft(of currentScreen: NSScreen, screens: [NSScreen]) -> NSScreen? {
        let sorted = screensSortedHorizontally(screens)
        guard let currentIndex = sorted.firstIndex(of: currentScreen) else { return nil }
        if currentIndex > 0 {
            return sorted[currentIndex - 1]
        } else {
            // Wrap around to rightmost screen
            return sorted.last
        }
    }
    
    /// Finds the screen to the right of the current screen in horizontal arrangement.
    public static func screenRight(of currentScreen: NSScreen, screens: [NSScreen]) -> NSScreen? {
        let sorted = screensSortedHorizontally(screens)
        guard let currentIndex = sorted.firstIndex(of: currentScreen) else { return nil }
        if currentIndex < sorted.count - 1 {
            return sorted[currentIndex + 1]
        } else {
            // Wrap around to leftmost screen
            return sorted.first
        }
    }
}
