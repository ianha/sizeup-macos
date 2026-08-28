import XCTest
@testable import SizeUp

final class ScreenGeometryTests: XCTestCase {
    
    let primaryHeight: CGFloat = 1080.0
    
    func testAppKitToAccessibilityCoordinateConversion() {
        let appKitRect = CGRect(x: 0, y: 56, width: 1920, height: 1000)
        let axRect = ScreenGeometry.appKitToAccessibility(rect: appKitRect, primaryScreenHeight: primaryHeight)
        
        XCTAssertEqual(axRect.origin.x, 0)
        XCTAssertEqual(axRect.origin.y, 24)
        XCTAssertEqual(axRect.size.width, 1920)
        XCTAssertEqual(axRect.size.height, 1000)
        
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
        XCTAssertEqual(result.origin.x, 480)
        XCTAssertEqual(result.origin.y, 274)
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
        XCTAssertEqual(result.origin.y, 524)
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
    
    func testFullscreenMovementBetweenScreensMaintainsExactFullscreen() {
        // Screen 1: MacBook built-in screen visible work area (e.g. 1512x944 at y: 38)
        let screen1Visible = CGRect(x: 0, y: 38, width: 1512, height: 944)
        // Screen 2: External display visible work area (e.g. 1920x1055 at x: 1512, y: 25)
        let screen2Visible = CGRect(x: 1512, y: 25, width: 1920, height: 1055)
        
        // Window is Fullscreen on Screen 1
        let fsWindowOnScreen1 = ScreenGeometry.fullscreen(in: screen1Visible)
        
        // Move to Screen 2
        let movedToScreen2 = ScreenGeometry.moveToScreen(
            windowRect: fsWindowOnScreen1,
            currentScreenRect: screen1Visible,
            targetScreenRect: screen2Visible
        )
        
        // Must be EXACTLY Fullscreen on Screen 2
        XCTAssertEqual(movedToScreen2, ScreenGeometry.fullscreen(in: screen2Visible))
        
        // Move back to Screen 1
        let movedBackToScreen1 = ScreenGeometry.moveToScreen(
            windowRect: movedToScreen2,
            currentScreenRect: screen2Visible,
            targetScreenRect: screen1Visible
        )
        
        // Must be EXACTLY Fullscreen on Screen 1 without any drift or enlargement
        XCTAssertEqual(movedBackToScreen1, ScreenGeometry.fullscreen(in: screen1Visible))
    }
    
    func testHalvesMovementBetweenScreensMaintainsExactHalves() {
        let screen1Visible = CGRect(x: 0, y: 38, width: 1512, height: 944)
        let screen2Visible = CGRect(x: 1512, y: 25, width: 1920, height: 1055)
        
        // Left Half on Screen 1
        let leftHalfScreen1 = ScreenGeometry.leftHalf(in: screen1Visible)
        let movedToScreen2 = ScreenGeometry.moveToScreen(
            windowRect: leftHalfScreen1,
            currentScreenRect: screen1Visible,
            targetScreenRect: screen2Visible
        )
        XCTAssertEqual(movedToScreen2, ScreenGeometry.leftHalf(in: screen2Visible))
        
        // Right Half on Screen 2 moved back to Screen 1
        let rightHalfScreen2 = ScreenGeometry.rightHalf(in: screen2Visible)
        let movedBack = ScreenGeometry.moveToScreen(
            windowRect: rightHalfScreen2,
            currentScreenRect: screen2Visible,
            targetScreenRect: screen1Visible
        )
        XCTAssertEqual(movedBack, ScreenGeometry.rightHalf(in: screen1Visible))
    }
    
    func testCustomSizedWindowMaintainsExactDimensions() {
        let screen1Visible = CGRect(x: 0, y: 38, width: 1512, height: 944)
        let screen2Visible = CGRect(x: 1512, y: 25, width: 2560, height: 1415)
        
        // Custom window size: 800 x 600
        let customWindow = CGRect(x: 100, y: 100, width: 800, height: 600)
        
        let movedToScreen2 = ScreenGeometry.moveToScreen(
            windowRect: customWindow,
            currentScreenRect: screen1Visible,
            targetScreenRect: screen2Visible
        )
        
        // Dimensions must be exactly preserved: 800 x 600
        XCTAssertEqual(movedToScreen2.width, 800)
        XCTAssertEqual(movedToScreen2.height, 600)
        
        // Move back to screen 1
        let movedBack = ScreenGeometry.moveToScreen(
            windowRect: movedToScreen2,
            currentScreenRect: screen2Visible,
            targetScreenRect: screen1Visible
        )
        
        XCTAssertEqual(movedBack.width, 800)
        XCTAssertEqual(movedBack.height, 600)
    }
    
    func testPresetDetectionWithTolerance() {
        let screenRect = CGRect(x: 0, y: 38, width: 1512, height: 944)
        
        // Window slightly offset by 2px (e.g. app titlebar / border constraint)
        let fsWithNoise = CGRect(x: 0, y: 38, width: 1510, height: 944)
        let detected = ScreenGeometry.detectPreset(windowRect: fsWithNoise, in: screenRect, tolerance: 10)
        XCTAssertEqual(detected, .fullscreen)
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
