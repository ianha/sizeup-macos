import Foundation
import Carbon
import AppKit

/// Representation of a global hotkey configuration.
public struct HotKeyDefinition: Identifiable {
    public let id: UInt32
    public let action: WindowAction
    public let keyCode: UInt32
    public let carbonModifiers: UInt32
    public let displayShortcut: String
    public let description: String
    
    public init(id: UInt32, action: WindowAction, keyCode: UInt32, carbonModifiers: UInt32, displayShortcut: String, description: String) {
        self.id = id
        self.action = action
        self.keyCode = keyCode
        self.carbonModifiers = carbonModifiers
        self.displayShortcut = displayShortcut
        self.description = description
    }
}

/// Global Hotkey Manager using macOS Carbon EventHotKey API.
public final class HotKeyManager {
    public static let shared = HotKeyManager()
    
    // Carbon virtual key codes
    public static let kVK_ANSI_M: UInt32 = 0x2E        // 46
    public static let kVK_ANSI_C: UInt32 = 0x08        // 8
    public static let kVK_LeftArrow: UInt32 = 0x7B     // 123
    public static let kVK_RightArrow: UInt32 = 0x7C    // 124
    public static let kVK_DownArrow: UInt32 = 0x7D     // 125
    public static let kVK_UpArrow: UInt32 = 0x7E       // 126
    
    // Carbon modifiers
    public static let modCtrlOptCmd: UInt32 = UInt32(controlKey | optionKey | cmdKey)
    public static let modCtrlOpt: UInt32 = UInt32(controlKey | optionKey)
    
    private let signature: OSType = 0x535A5550 // 'SZUP' in 4-byte ASCII
    private var registeredHotKeys: [UInt32: EventHotKeyRef] = [:]
    private var actionHandlers: [UInt32: () -> Void] = [:]
    private var eventHandler: EventHandlerRef?
    
    public let definitions: [HotKeyDefinition] = [
        HotKeyDefinition(
            id: 1,
            action: .fullscreen,
            keyCode: kVK_ANSI_M,
            carbonModifiers: modCtrlOptCmd,
            displayShortcut: "⌃⌥⌘M",
            description: "Fullscreen (fill visible work area)"
        ),
        HotKeyDefinition(
            id: 2,
            action: .center50,
            keyCode: kVK_ANSI_C,
            carbonModifiers: modCtrlOptCmd,
            displayShortcut: "⌃⌥⌘C",
            description: "50% reduce from fullscreen & center"
        ),
        HotKeyDefinition(
            id: 3,
            action: .leftHalf,
            keyCode: kVK_LeftArrow,
            carbonModifiers: modCtrlOptCmd,
            displayShortcut: "⌃⌥⌘←",
            description: "Window fills left half of screen"
        ),
        HotKeyDefinition(
            id: 4,
            action: .rightHalf,
            keyCode: kVK_RightArrow,
            carbonModifiers: modCtrlOptCmd,
            displayShortcut: "⌃⌥⌘→",
            description: "Window fills right half of screen"
        ),
        HotKeyDefinition(
            id: 5,
            action: .bottomHalf,
            keyCode: kVK_DownArrow,
            carbonModifiers: modCtrlOptCmd,
            displayShortcut: "⌃⌥⌘↓",
            description: "Window fills bottom half of screen"
        ),
        HotKeyDefinition(
            id: 6,
            action: .moveScreenLeft,
            keyCode: kVK_LeftArrow,
            carbonModifiers: modCtrlOpt,
            displayShortcut: "⌃⌥←",
            description: "Move window to screen left"
        ),
        HotKeyDefinition(
            id: 7,
            action: .moveScreenRight,
            keyCode: kVK_RightArrow,
            carbonModifiers: modCtrlOpt,
            displayShortcut: "⌃⌥→",
            description: "Move window to screen right"
        ),
        HotKeyDefinition(
            id: 8,
            action: .topHalf,
            keyCode: kVK_UpArrow,
            carbonModifiers: modCtrlOptCmd,
            displayShortcut: "⌃⌥⌘↑",
            description: "Window fills top half of screen"
        )
    ]
    
    private init() {}
    
    deinit {
        unregisterAll()
        if let handler = eventHandler {
            RemoveEventHandler(handler)
        }
    }
    
    /// Installs Carbon event handler and registers all default global hotkeys.
    public func registerAll() {
        installCarbonEventHandler()
        
        for def in definitions {
            register(definition: def) {
                WindowManager.shared.performAction(def.action)
            }
        }
    }
    
    /// Unregisters all active hotkeys.
    public func unregisterAll() {
        for (_, ref) in registeredHotKeys {
            UnregisterEventHotKey(ref)
        }
        registeredHotKeys.removeAll()
        actionHandlers.removeAll()
    }
    
    private func register(definition: HotKeyDefinition, handler: @escaping () -> Void) {
        let hotKeyID = EventHotKeyID(signature: signature, id: definition.id)
        var hotKeyRef: EventHotKeyRef?
        
        let status = RegisterEventHotKey(
            definition.keyCode,
            definition.carbonModifiers,
            hotKeyID,
            GetApplicationEventTarget(),
            0,
            &hotKeyRef
        )
        
        if status == noErr, let ref = hotKeyRef {
            registeredHotKeys[definition.id] = ref
            actionHandlers[definition.id] = handler
        } else {
            print("SizeUp: Failed to register hotkey \(definition.displayShortcut), status: \(status)")
        }
    }
    
    private func installCarbonEventHandler() {
        guard eventHandler == nil else { return }
        
        var eventType = EventTypeSpec(
            eventClass: OSType(kEventClassKeyboard),
            eventKind: UInt32(kEventHotKeyPressed)
        )
        
        let handler: EventHandlerUPP = { _, theEvent, _ -> OSStatus in
            return HotKeyManager.handleCarbonEvent(theEvent: theEvent)
        }
        
        InstallEventHandler(
            GetApplicationEventTarget(),
            handler,
            1,
            &eventType,
            nil,
            &eventHandler
        )
    }
    
    private static func handleCarbonEvent(theEvent: EventRef?) -> OSStatus {
        guard let theEvent = theEvent else { return OSStatus(eventNotHandledErr) }
        
        var hotKeyID = EventHotKeyID()
        let status = GetEventParameter(
            theEvent,
            EventParamName(kEventParamDirectObject),
            EventParamType(typeEventHotKeyID),
            nil,
            MemoryLayout<EventHotKeyID>.size,
            nil,
            &hotKeyID
        )
        
        guard status == noErr, hotKeyID.signature == HotKeyManager.shared.signature else {
            return OSStatus(eventNotHandledErr)
        }
        
        DispatchQueue.main.async {
            if let action = HotKeyManager.shared.actionHandlers[hotKeyID.id] {
                action()
            }
        }
        
        return noErr
    }
}
