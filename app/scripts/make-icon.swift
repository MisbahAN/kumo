// Draws kumo's icon (candles on a cloud) and writes app/AppIcon.icns.
// Run from the repo root: swift app/scripts/make-icon.swift
import AppKit

func color(_ hex: UInt32) -> NSColor {
    NSColor(
        srgbRed: CGFloat(hex >> 16 & 0xff) / 255, green: CGFloat(hex >> 8 & 0xff) / 255,
        blue: CGFloat(hex & 0xff) / 255, alpha: 1)
}

func draw(_ size: Int) -> Data? {
    guard
        let bitmap = NSBitmapImageRep(
            bitmapDataPlanes: nil, pixelsWide: size, pixelsHigh: size, bitsPerSample: 8,
            samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
            bytesPerRow: 0, bitsPerPixel: 0)
    else { return nil }
    NSGraphicsContext.saveGraphicsState()
    defer { NSGraphicsContext.restoreGraphicsState() }
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
    // Everything below is laid out on a 1024 point canvas.
    let scale = NSAffineTransform()
    scale.scale(by: CGFloat(size) / 1024)
    scale.concat()

    let tile = NSBezierPath(
        roundedRect: NSRect(x: 100, y: 100, width: 824, height: 824), xRadius: 185, yRadius: 185)
    NSGradient(starting: color(0xdce9ff), ending: color(0xffffff))?.draw(in: tile, angle: 90)

    let cloud = NSBezierPath()
    cloud.appendOval(in: NSRect(x: 215, y: 255, width: 270, height: 250))
    cloud.appendOval(in: NSRect(x: 350, y: 290, width: 360, height: 340))
    cloud.appendOval(in: NSRect(x: 570, y: 255, width: 250, height: 230))
    cloud.appendRoundedRect(
        NSRect(x: 215, y: 255, width: 605, height: 140), xRadius: 70, yRadius: 70)
    color(0xaac6ff).setFill()
    cloud.fill()

    // (center x, body bottom, body height, wick bottom, wick height, color)
    let candles: [(CGFloat, CGFloat, CGFloat, CGFloat, CGFloat, UInt32)] = [
        (345, 330, 170, 285, 270, 0x131722),
        (512, 420, 230, 360, 360, 0x2962ff),
        (679, 520, 190, 465, 300, 0x2962ff),
    ]
    for (x, bottom, height, wickBottom, wickHeight, hex) in candles {
        color(hex).setFill()
        NSRect(x: x - 9, y: wickBottom, width: 18, height: wickHeight).fill()
        NSBezierPath(
            roundedRect: NSRect(x: x - 55, y: bottom, width: 110, height: height), xRadius: 18,
            yRadius: 18
        ).fill()
    }
    return bitmap.representation(using: .png, properties: [:])
}

let set = URL(filePath: NSTemporaryDirectory()).appending(path: "kumo.iconset")
try FileManager.default.createDirectory(at: set, withIntermediateDirectories: true)
for size in [16, 32, 128, 256, 512] {
    try draw(size)?.write(to: set.appending(path: "icon_\(size)x\(size).png"))
    try draw(size * 2)?.write(to: set.appending(path: "icon_\(size)x\(size)@2x.png"))
}
let iconutil = Process()
iconutil.executableURL = URL(filePath: "/usr/bin/iconutil")
iconutil.arguments = ["-c", "icns", set.path, "-o", "app/AppIcon.icns"]
try iconutil.run()
iconutil.waitUntilExit()
exit(iconutil.terminationStatus)
