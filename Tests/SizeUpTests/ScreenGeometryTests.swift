import XCTest
@testable import SizeUp

final class ScreenGeometryTests: XCTestCase {
    
    let primaryHeight: CGFloat = 1080.0
    
    func testAppKitToAccessibilityCoordinateConversion() {
        // AppKit screen: (0, 0, 1920, 1080)
        // With menu bar (height 24) and dock (height 56 at bottom):
        // visibleFrame in AppKit: x: 0, y: 56, w: 1920, h: 1000
        // Expected Accessibility: x: 0, y: 1080 - (56 + 1000) = 24, w: 1920, h: 1000
        let appKitRect = CGRect(x: 0, y: 56, width: 1920, height: 1000)
        let axRect = ScreenGeometry.appKitToAccessibility(rect: appKitRect, primaryScreenHeight: primaryHeight)
        
        XCTAssertEqual(axRect.origin.x, 0)
        XCTAssertEqual(axRect.origin.y, 24)
        XCTAssertEqual(axRect.size.width, 1920)
        XCTAssertEqual(axRect.size.height, 1000)
        
        // Convert back
        let backAppKit = ScreenGeometry.accessibilityToAppKit(rect: axRect, primaryScreenHeight: primaryHeight)
        XCTAssertEqual(backAppKit, appKitRect)
    }
    
    func testFullscreen() {
        let workArea = CGRect(x: 0, y: 24, width: 1920, height: 1000)
        let result = ScreenGeometry.fullscreen(in: workArea)
        XCTAssertEqual(result, workArea)
    }
    
    func testCenter50Percent() {
        let workArea = CGRect(x: 0, y: 24, width: 1920, height: 1000)
        let result = ScreenGeometry.center50Percent(in: workArea)
        
        XCTAssertEqual(result.width, 960)
        XCTAssertEqual(result.height, 500)
        XCTAssertEqual(result.origin.x, 480) // 0 + (1920 - 960)/2
        XCTAssertEqual(result.origin.y, 274) // 24 + (1000 - 500)/2
    }
    
    func testLeftHalf() {
        let workArea = CGRect(x: 0, y: 24, width: 1920, height: 1000)
        let result = ScreenGeometry.leftHalf(in: workArea)
        
        XCTAssertEqual(result.origin.x, 0)
        XCTAssertEqual(result.origin.y, 24)
        XCTAssertEqual(result.width, 960)
        XCTAssertEqual(result.height, 1000)
    }
    
    func testRightHalf() {
        let workArea = CGRect(x: 0, y: 24, width: 1920, height: 1000)
        let result = ScreenGeometry.rightHalf(in: workArea)
        
        XCTAssertEqual(result.origin.x, 960)
        XCTAssertEqual(result.origin.y, 24)
        XCTAssertEqual(result.width, 960)
        XCTAssertEqual(result.height, 1000)
    }
    
    func testBottomHalf() {
        let workArea = CGRect(x: 0, y: 24, width: 1920, height: 1000)
        let result = ScreenGeometry.bottomHalf(in: workArea)
        
        XCTAssertEqual(result.origin.x, 0)
        XCTAssertEqual(result.origin.y, 524) // 24 + 500
        XCTAssertEqual(result.width, 1920)
        XCTAssertEqual(result.height, 500)
    }
    
    func testTopHalf() {
        let workArea = CGRect(x: 0, y: 24, width: 1920, height: 1000)
        let result = ScreenGeometry.topHalf(in: workArea)
        
        XCTAssertEqual(result.origin.x, 0)
        XCTAssertEqual(result.origin.y, 24)
        XCTAssertEqual(result.width, 1920)
        XCTAssertEqual(result.height, 500)
    }
    
    func testMoveToScreenProportions() {
        let screen1 = CGRect(x: 0, y: 0, width: 1920, height: 1080)
        let screen2 = CGRect(x: 1920, y: 0, width: 2560, height: 1440)
        
        // Window on screen 1 is left half: (0, 0, 960, 1080)
        let windowRect = CGRect(x: 0, y: 0, width: 960, height: 1080)
        let moved = ScreenGeometry.moveToScreen(
            windowRect: windowRect,
            currentScreenRect: screen1,
            targetScreenRect: screen2
        )
        
        XCTAssertEqual(moved.origin.x, 1920)
        XCTAssertEqual(moved.origin.y, 0)
        XCTAssertEqual(moved.width, 1280) // 50% of 2560
        XCTAssertEqual(moved.height, 1440) // 100% of 1440
    }
    
    func testHotKeyDefinitions() {
        let hotkeys = HotKeyManager.shared.definitions
        XCTAssertEqual(hotkeys.count, 8)
        
        let fullscreen = hotkeys.first { $0.action == .fullscreen }
        XCTAssertNotNil(fullscreen)
        XCTAssertEqual(fullscreen?.displayShortcut, "⌃⌥⌘M")
        
        let center50 = hotkeys.first { $0.action == .center50 }
        XCTAssertNotNil(center50)
        XCTAssertEqual(center50?.displayShortcut, "⌃⌥⌘C")
        
        let leftHalf = hotkeys.first { $0.action == .leftHalf }
        XCTAssertNotNil(leftHalf)
        XCTAssertEqual(leftHalf?.displayShortcut, "⌃⌥⌘←")
        
        let rightHalf = hotkeys.first { $0.action == .rightHalf }
        XCTAssertNotNil(rightHalf)
        XCTAssertEqual(rightHalf?.displayShortcut, "⌃⌥⌘→")
        
        let bottomHalf = hotkeys.first { $0.action == .bottomHalf }
        XCTAssertNotNil(bottomHalf)
        XCTAssertEqual(bottomHalf?.displayShortcut, "⌃⌥⌘↓")
        
        let moveLeft = hotkeys.first { $0.action == .moveScreenLeft }
        XCTAssertNotNil(moveLeft)
        XCTAssertEqual(moveLeft?.displayShortcut, "⌃⌥←")
        
        let moveRight = hotkeys.first { $0.action == .moveScreenRight }
        XCTAssertNotNil(moveRight)
        XCTAssertEqual(moveRight?.displayShortcut, "⌃⌥→")
    }
}
