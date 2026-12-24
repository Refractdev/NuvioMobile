import AppKit
import CoreText
import ImageIO
import UniformTypeIdentifiers

struct IconVariant {
    let assetName: String
    let accent: (red: CGFloat, green: CGFloat, blue: CGFloat)
}

guard CommandLine.arguments.count == 2 else {
    fputs("Usage: generate-reelo-app-icons.swift <Assets.xcassets path>\n", stderr)
    exit(2)
}

let assetsURL = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
let variants = [
    IconVariant(assetName: "AppIcon", accent: (0.87, 0.23, 0.29)),
    IconVariant(assetName: "AppIconArcticBlue", accent: (0.28, 0.65, 0.86)),
    IconVariant(assetName: "AppIconCopper", accent: (0.76, 0.43, 0.27)),
    IconVariant(assetName: "AppIconEmerald", accent: (0.24, 0.68, 0.48)),
    IconVariant(assetName: "AppIconGold", accent: (0.86, 0.66, 0.27)),
    IconVariant(assetName: "AppIconGraphite", accent: (0.76, 0.78, 0.81)),
    IconVariant(assetName: "AppIconRoseGold", accent: (0.82, 0.48, 0.55)),
]

for variant in variants {
    let outputURL = assetsURL
        .appendingPathComponent("\(variant.assetName).appiconset", isDirectory: true)
        .appendingPathComponent("app-icon-1024.png")
    try writeIcon(accent: variant.accent, to: outputURL)
}

func writeIcon(
    accent: (red: CGFloat, green: CGFloat, blue: CGFloat),
    to outputURL: URL
) throws {
    let size = 1024
    let colorSpace = CGColorSpace(name: CGColorSpace.sRGB)!
    let bitmapInfo = CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue)
        .union(.byteOrder32Big)
    guard let context = CGContext(
        data: nil,
        width: size,
        height: size,
        bitsPerComponent: 8,
        bytesPerRow: 0,
        space: colorSpace,
        bitmapInfo: bitmapInfo.rawValue
    ) else {
        throw IconError.couldNotCreateBitmap
    }

    context.setAllowsAntialiasing(true)
    context.setShouldAntialias(true)
    context.setFillColor(CGColor(srgbRed: 0.055, green: 0.059, blue: 0.071, alpha: 1))
    context.fill(CGRect(x: 0, y: 0, width: size, height: size))

    let foreground = CGColor(
        srgbRed: accent.red,
        green: accent.green,
        blue: accent.blue,
        alpha: 1
    )
    let font = CTFontCreateWithName("HelveticaNeue-Bold" as CFString, 700, nil)
    let attributes: [NSAttributedString.Key: Any] = [
        NSAttributedString.Key(kCTFontAttributeName as String): font,
        NSAttributedString.Key(kCTForegroundColorAttributeName as String): foreground,
    ]
    let line = CTLineCreateWithAttributedString(
        NSAttributedString(string: "R", attributes: attributes)
    )
    let glyphBounds = CTLineGetBoundsWithOptions(line, .useGlyphPathBounds)
    context.textPosition = CGPoint(
        x: (CGFloat(size) - glyphBounds.width) / 2 - glyphBounds.minX,
        y: (CGFloat(size) - glyphBounds.height) / 2 - glyphBounds.minY
    )
    CTLineDraw(line, context)

    guard let image = context.makeImage() else {
        throw IconError.couldNotCreateBitmap
    }
    guard let destination = CGImageDestinationCreateWithURL(
        outputURL as CFURL,
        UTType.png.identifier as CFString,
        1,
        nil
    ) else {
        throw IconError.couldNotCreateFile(outputURL.path)
    }
    CGImageDestinationAddImage(destination, image, nil)
    guard CGImageDestinationFinalize(destination) else {
        throw IconError.couldNotCreateFile(outputURL.path)
    }
}

enum IconError: Error {
    case couldNotCreateBitmap
    case couldNotCreateFile(String)
}
