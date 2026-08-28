import Foundation
import CoreGraphics
import AppKit

/// Mathematical operations and coordinate transformations for multi-display macOS window management.
public struct ScreenGeometry {
    
    /// Converts a rectangle from AppKit coordinates (Y-up, origin at bottom-left of primary screen)
    /// to Accessibility/Quartz coordinates (Y-down, origin at top-left of primary screen).
    public static func appKitToAccessibility(rect: CGRect, primaryScreenHeight: CGFloat) -> CGRect {
        let axY = primaryScreenHeight - (rect.origin.y + rect.size.height)
        return CGRect(
            x: round(rect.origin.x),
            y: round(axY),
            width: round(rect.size.width),
            height: round(rect.size.height)
        )
    }
    
    /// Converts a rectangle from Accessibility/Quartz coordinates (Y-down, origin at top-left of primary screen)
    /// to AppKit coordinates (Y-up, origin at bottom-left of primary screen).
    public static func accessibilityToAppKit(rect: CGRect, primaryScreenHeight: CGFloat) -> CGRect {
        let appKitY = primaryScreenHeight - (rect.origin.y + rect.size.height)
        return CGRect(
            x: round(rect.origin.x),
            y: round(appKitY),
            width: round(rect.size.width),
            height: round(rect.size.height)
        )
    }
    
    /// Returns the full visible work area (accounting for Dock and Menu Bar) in Accessibility coordinates.
    public static func visibleFrameInAccessibility(for screen: NSScreen, primaryScreenHeight: CGFloat) -> CGRect {
        return appKitToAccessibility(rect: screen.visibleFrame, primaryScreenHeight: primaryScreenHeight)
    }
    
    /// Calculates the rectangle for Fullscreen (fills the entire visible work area).
    public static func fullscreen(in screenRect: CGRect) -> CGRect {
        return CGRect(
            x: round(screenRect.origin.x),
            y: round(screenRect.origin.y),
            width: round(screenRect.width),
            height: round(screenRect.height)
        )
    }
    
    /// Calculates the rectangle for 50% reduced size centered on the screen.
    public static func center50Percent(in screenRect: CGRect) -> CGRect {
        let width = round(screenRect.width * 0.5)
        let height = round(screenRect.height * 0.5)
        let x = round(screenRect.origin.x + (screenRect.width - width) / 2.0)
        let y = round(screenRect.origin.y + (screenRect.height - height) / 2.0)
        return CGRect(x: x, y: y, width: width, height: height)
    }
    
    /// Calculates the rectangle for the left half of the screen.
    public static func leftHalf(in screenRect: CGRect) -> CGRect {
        let width = round(screenRect.width / 2.0)
        let height = round(screenRect.height)
        let x = round(screenRect.origin.x)
        let y = round(screenRect.origin.y)
        return CGRect(x: x, y: y, width: width, height: height)
    }
    
    /// Calculates the rectangle for the right half of the screen.
    public static func rightHalf(in screenRect: CGRect) -> CGRect {
        let width = round(screenRect.width / 2.0)
        let height = round(screenRect.height)
        let x = round(screenRect.origin.x + (screenRect.width - width))
        let y = round(screenRect.origin.y)
        return CGRect(x: x, y: y, width: width, height: height)
    }
    
    /// Calculates the rectangle for the bottom half of the screen (in AX coordinates where Y points down).
    public static func bottomHalf(in screenRect: CGRect) -> CGRect {
        let width = round(screenRect.width)
        let height = round(screenRect.height / 2.0)
        let x = round(screenRect.origin.x)
        let y = round(screenRect.origin.y + (screenRect.height - height))
        return CGRect(x: x, y: y, width: width, height: height)
    }
    
    /// Calculates the rectangle for the top half of the screen (in AX coordinates where Y points down).
    public static func topHalf(in screenRect: CGRect) -> CGRect {
        let width = round(screenRect.width)
        let height = round(screenRect.height / 2.0)
        let x = round(screenRect.origin.x)
        let y = round(screenRect.origin.y)
        return CGRect(x: x, y: y, width: width, height: height)
    }
    
    /// Detects if a window frame matches a standard preset on a screen within a given tolerance.
    public static func detectPreset(windowRect: CGRect, in screenRect: CGRect, tolerance: CGFloat = 35.0) -> WindowAction? {
        // Check Fullscreen
        let fs = fullscreen(in: screenRect)
        if isApproximatelyEqual(windowRect, fs, tolerance: tolerance) {
            return .fullscreen
        }
        
        // Check Left Half
        let lh = leftHalf(in: screenRect)
        if isApproximatelyEqual(windowRect, lh, tolerance: tolerance) {
            return .leftHalf
        }
        
        // Check Right Half
        let rh = rightHalf(in: screenRect)
        if isApproximatelyEqual(windowRect, rh, tolerance: tolerance) {
            return .rightHalf
        }
        
        // Check Bottom Half
        let bh = bottomHalf(in: screenRect)
        if isApproximatelyEqual(windowRect, bh, tolerance: tolerance) {
            return .bottomHalf
        }
        
        // Check Top Half
        let th = topHalf(in: screenRect)
        if isApproximatelyEqual(windowRect, th, tolerance: tolerance) {
            return .topHalf
        }
        
        // Check Center 50%
        let c50 = center50Percent(in: screenRect)
        if isApproximatelyEqual(windowRect, c50, tolerance: tolerance) {
            return .center50
        }
        
        return nil
    }
    
    /// Helper to check if two rects are approximately equal within a tolerance.
    public static func isApproximatelyEqual(_ r1: CGRect, _ r2: CGRect, tolerance: CGFloat = 35.0) -> Bool {
        return abs(r1.origin.x - r2.origin.x) <= tolerance &&
               abs(r1.origin.y - r2.origin.y) <= tolerance &&
               abs(r1.size.width - r2.size.width) <= tolerance &&
               abs(r1.size.height - r2.size.height) <= tolerance
    }
    
    /// Calculates the new window rectangle when moving from `currentScreen` to `targetScreen`.
    /// Preserves standard preset layouts (Fullscreen, Halves, Center) pixel-perfectly on the target screen,
    /// and maintains exact dimensions for custom-sized windows without distortion or drift.
    public static func moveToScreen(
        windowRect: CGRect,
        currentScreenRect: CGRect,
        targetScreenRect: CGRect
    ) -> CGRect {
        guard currentScreenRect.width > 0, currentScreenRect.height > 0 else {
            return targetScreenRect
        }
        
        // 1. If window matches a known layout preset on the current screen, apply that exact preset on the target screen
        if let preset = detectPreset(windowRect: windowRect, in: currentScreenRect) {
            switch preset {
            case .fullscreen:
                return fullscreen(in: targetScreenRect)
            case .leftHalf:
                return leftHalf(in: targetScreenRect)
            case .rightHalf:
                return rightHalf(in: targetScreenRect)
            case .bottomHalf:
                return bottomHalf(in: targetScreenRect)
            case .topHalf:
                return topHalf(in: targetScreenRect)
            case .center50:
                return center50Percent(in: targetScreenRect)
            default:
                break
            }
        }
        
        // 2. Otherwise (custom sized window), preserve exact dimensions, clamped only if larger than target screen
        let targetW = min(windowRect.width, targetScreenRect.width)
        let targetH = min(windowRect.height, targetScreenRect.height)
        
        // Map relative center point to target screen
        let relCenterX = (windowRect.midX - currentScreenRect.minX) / currentScreenRect.width
        let relCenterY = (windowRect.midY - currentScreenRect.minY) / currentScreenRect.height
        
        var targetX = targetScreenRect.minX + (targetScreenRect.width * relCenterX) - (targetW / 2.0)
        var targetY = targetScreenRect.minY + (targetScreenRect.height * relCenterY) - (targetH / 2.0)
        
        // Clamp within target screen visible bounds
        if targetX + targetW > targetScreenRect.maxX {
            targetX = targetScreenRect.maxX - targetW
        }
        if targetX < targetScreenRect.minX {
            targetX = targetScreenRect.minX
        }
        if targetY + targetH > targetScreenRect.maxY {
            targetY = targetScreenRect.maxY - targetH
        }
        if targetY < targetScreenRect.minY {
            targetY = targetScreenRect.minY
        }
        
        return CGRect(
            x: round(targetX),
            y: round(targetY),
            width: round(targetW),
            height: round(targetH)
        )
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
