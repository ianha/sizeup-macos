import Cocoa
import CoreGraphics

func renderIcon(size: CGFloat) -> NSImage {
    let image = NSImage(size: NSSize(width: size, height: size))
    image.lockFocus()
    
    guard let ctx = NSGraphicsContext.current?.cgContext else {
        image.unlockFocus()
        return image
    }
    
    // Background squircle / rounded rect
    let padding = size * 0.08
    let rect = CGRect(x: padding, y: padding, width: size - 2 * padding, height: size - 2 * padding)
    let cornerRadius = size * 0.22
    let path = CGPath(roundedRect: rect, cornerWidth: cornerRadius, cornerHeight: cornerRadius, transform: nil)
    
    // Background gradient: sleek dark-to-indigo/blue
    let colors = [
        NSColor(calibratedRed: 0.12, green: 0.14, blue: 0.22, alpha: 1.0).cgColor,
        NSColor(calibratedRed: 0.05, green: 0.06, blue: 0.10, alpha: 1.0).cgColor
    ] as CFArray
    let colorSpace = CGColorSpaceCreateDeviceRGB()
    let gradient = CGGradient(colorsSpace: colorSpace, colors: colors, locations: [0.0, 1.0])!
    
    ctx.saveGState()
    ctx.addPath(path)
    ctx.clip()
    ctx.drawLinearGradient(gradient, start: CGPoint(x: 0, y: size), end: CGPoint(x: 0, y: 0), options: [])
    ctx.restoreGState()
    
    // Squircle border
    ctx.saveGState()
    ctx.addPath(path)
    ctx.setStrokeColor(NSColor(white: 1.0, alpha: 0.15).cgColor)
    ctx.setLineWidth(size * 0.015)
    ctx.strokePath()
    ctx.restoreGState()
    
    // Draw window grid / quadrants in center
    let innerPadding = size * 0.26
    let innerW = size - 2 * innerPadding
    let innerH = innerW * 0.72
    let innerY = (size - innerH) / 2.0
    let gridRect = CGRect(x: innerPadding, y: innerY, width: innerW, height: innerH)
    
    let gap = size * 0.03
    let quadW = (innerW - gap) / 2.0
    let quadH = (innerH - gap) / 2.0
    let quadCorner = size * 0.04
    
    let quads = [
        CGRect(x: gridRect.minX, y: gridRect.minY + quadH + gap, width: quadW, height: quadH), // Top-left
        CGRect(x: gridRect.minX + quadW + gap, y: gridRect.minY + quadH + gap, width: quadW, height: quadH), // Top-right
        CGRect(x: gridRect.minX, y: gridRect.minY, width: quadW, height: quadH), // Bottom-left
        CGRect(x: gridRect.minX + quadW + gap, y: gridRect.minY, width: quadW, height: quadH)  // Bottom-right
    ]
    
    let accentColors = [
        NSColor(calibratedRed: 0.25, green: 0.55, blue: 0.98, alpha: 0.95), // Blue
        NSColor(calibratedRed: 0.30, green: 0.75, blue: 0.95, alpha: 0.85), // Cyan
        NSColor(calibratedRed: 0.35, green: 0.85, blue: 0.75, alpha: 0.85), // Teal
        NSColor(calibratedRed: 0.50, green: 0.45, blue: 0.95, alpha: 0.85)  // Purple
    ]
    
    for (i, q) in quads.enumerated() {
        let qPath = CGPath(roundedRect: q, cornerWidth: quadCorner, cornerHeight: quadCorner, transform: nil)
        ctx.saveGState()
        ctx.addPath(qPath)
        ctx.setFillColor(accentColors[i].cgColor)
        ctx.fillPath()
        ctx.restoreGState()
    }
    
    image.unlockFocus()
    return image
}

let fileManager = FileManager.default
let iconsetDir = "AppIcon.iconset"
try? fileManager.removeItem(atPath: iconsetDir)
try? fileManager.createDirectory(atPath: iconsetDir, withIntermediateDirectories: true)

let sizes: [(String, CGFloat)] = [
    ("icon_16x16.png", 16),
    ("icon_16x16@2x.png", 32),
    ("icon_32x32.png", 32),
    ("icon_32x32@2x.png", 64),
    ("icon_128x128.png", 128),
    ("icon_128x128@2x.png", 256),
    ("icon_256x256.png", 256),
    ("icon_256x256@2x.png", 512),
    ("icon_512x512.png", 512),
    ("icon_512x512@2x.png", 1024)
]

for (name, s) in sizes {
    let img = renderIcon(size: s)
    if let tiff = img.tiffRepresentation,
       let rep = NSBitmapImageRep(data: tiff),
       let png = rep.representation(using: .png, properties: [:]) {
        let path = "\(iconsetDir)/\(name)"
        try? png.write(to: URL(fileURLWithPath: path))
    }
}

print("Iconset generated in \(iconsetDir)")
