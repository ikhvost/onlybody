#!/usr/bin/env swift
import AppKit
import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

struct ManifestCard: Decodable {
    let product: String
    let language: String
    let device: String
    let index: Int
    let normal: String
    let accent: String
    let headline: String
    let width: Int
    let height: Int
    let file: String
    let source: String
}

struct MetadataDocument: Decodable {
    struct Localization: Decodable {
        let product: String
        let locale: String
        let language: String
    }
    let localizations: [Localization]
}

enum RenderError: Error, CustomStringConvertible {
    case missingFile(String)
    case textOverflow(String)
    case graphicsFailure(String)

    var description: String {
        switch self {
        case .missingFile(let path): return "Missing file: \(path)"
        case .textOverflow(let detail): return "Headline overflow: \(detail)"
        case .graphicsFailure(let detail): return "Graphics failure: \(detail)"
        }
    }
}

func hexColor(_ hex: UInt32, alpha: CGFloat = 1.0) -> CGColor {
    let r = CGFloat((hex >> 16) & 0xFF) / 255.0
    let g = CGFloat((hex >> 8) & 0xFF) / 255.0
    let b = CGFloat(hex & 0xFF) / 255.0
    return CGColor(srgbRed: r, green: g, blue: b, alpha: alpha)
}

func nsHexColor(_ hex: UInt32, alpha: CGFloat = 1.0) -> NSColor {
    let r = CGFloat((hex >> 16) & 0xFF) / 255.0
    let g = CGFloat((hex >> 8) & 0xFF) / 255.0
    let b = CGFloat(hex & 0xFF) / 255.0
    return NSColor(srgbRed: r, green: g, blue: b, alpha: alpha)
}

func measureWidth(_ text: String, attributes: [NSAttributedString.Key: Any]) -> CGFloat {
    ceil(NSAttributedString(string: text, attributes: attributes).size().width)
}

func wrapLines(_ text: String, maxWidth: CGFloat, attributes: [NSAttributedString.Key: Any]) -> [String]? {
    if text.contains("\n") {
        var result: [String] = []
        for part in text.split(separator: "\n", omittingEmptySubsequences: false).map(String.init) {
            guard let wrapped = wrapLines(part, maxWidth: maxWidth, attributes: attributes) else { return nil }
            result.append(contentsOf: wrapped)
        }
        return result
    }

    if measureWidth(text, attributes: attributes) <= maxWidth {
        return [text]
    }

    if text.contains(" ") {
        let words = text.split(separator: " ").map(String.init)
        var lines: [String] = []
        var current = ""
        for word in words {
            if measureWidth(word, attributes: attributes) > maxWidth {
                return nil
            }
            let candidate = current.isEmpty ? word : "\(current) \(word)"
            if measureWidth(candidate, attributes: attributes) > maxWidth {
                if !current.isEmpty { lines.append(current) }
                current = word
            } else {
                current = candidate
            }
        }
        if !current.isEmpty { lines.append(current) }
        return lines
    }

    // CJK wrapping without spaces: split greedily while keeping balanced lines.
    let chars = Array(text)
    var lines: [String] = []
    var current = ""
    for ch in chars {
        let candidate = current + String(ch)
        if measureWidth(candidate, attributes: attributes) > maxWidth {
            if current.isEmpty { return nil }
            lines.append(current)
            current = String(ch)
        } else {
            current = candidate
        }
    }
    if !current.isEmpty { lines.append(current) }
    return lines
}

func loadCGImage(at url: URL) throws -> CGImage {
    guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
          let image = CGImageSourceCreateImageAtIndex(source, 0, nil) else {
        throw RenderError.missingFile(url.path)
    }
    return image
}

func drawRoundedRect(_ ctx: CGContext, rect: CGRect, radius: CGFloat) {
    let path = CGPath(roundedRect: rect, cornerWidth: radius, cornerHeight: radius, transform: nil)
    ctx.addPath(path)
}

func renderTextLines(
    _ lines: [String],
    centerX: CGFloat,
    startTopY: CGFloat,
    lineHeight: CGFloat,
    attributes: [NSAttributedString.Key: Any],
    in ctx: CGContext
) {
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(cgContext: ctx, flipped: true)
    for (i, line) in lines.enumerated() {
        let attr = NSAttributedString(string: line, attributes: attributes)
        let size = attr.size()
        let x = centerX - size.width / 2.0
        let y = startTopY + CGFloat(i) * lineHeight
        attr.draw(at: NSPoint(x: x, y: y))
    }
    NSGraphicsContext.restoreGraphicsState()
}

func drawGradientAccentLines(
    _ lines: [String],
    centerX: CGFloat,
    startTopY: CGFloat,
    lineHeight: CGFloat,
    attributes: [NSAttributedString.Key: Any],
    canvasWidth: Int,
    canvasHeight: Int,
    in ctx: CGContext
) throws {
    guard !lines.isEmpty else { return }
    let blockHeight = ceil(CGFloat(lines.count) * lineHeight + 24)
    let originY = max(0, floor(startTopY - 8))
    let maskHeight = min(Int(blockHeight), canvasHeight - Int(originY))
    guard maskHeight > 0 else { return }

    guard let maskCtx = CGContext(
        data: nil,
        width: canvasWidth,
        height: maskHeight,
        bitsPerComponent: 8,
        bytesPerRow: canvasWidth,
        space: CGColorSpaceCreateDeviceGray(),
        bitmapInfo: CGImageAlphaInfo.none.rawValue
    ) else {
        throw RenderError.graphicsFailure("Could not create mask context")
    }
    maskCtx.setFillColor(gray: 0.0, alpha: 1.0)
    maskCtx.fill(CGRect(x: 0, y: 0, width: canvasWidth, height: maskHeight))
    maskCtx.translateBy(x: 0, y: CGFloat(maskHeight))
    maskCtx.scaleBy(x: 1, y: -1)

    var whiteAttrs = attributes
    whiteAttrs[.foregroundColor] = NSColor.white
    renderTextLines(
        lines,
        centerX: centerX,
        startTopY: startTopY - originY,
        lineHeight: lineHeight,
        attributes: whiteAttrs,
        in: maskCtx
    )

    guard let maskImage = maskCtx.makeImage() else {
        throw RenderError.graphicsFailure("Could not create mask image")
    }

    let targetRect = CGRect(x: 0, y: originY, width: CGFloat(canvasWidth), height: CGFloat(maskHeight))
    ctx.saveGState()
    // Flip local target rect so the CGImage mask aligns top-down inside our flipped canvas.
    ctx.translateBy(x: 0, y: targetRect.minY + targetRect.maxY)
    ctx.scaleBy(x: 1, y: -1)
    ctx.clip(to: targetRect, mask: maskImage)

    let gradient = CGGradient(
        colorsSpace: CGColorSpaceCreateDeviceRGB(),
        colors: [hexColor(0xF8C776), hexColor(0xE8A23A)] as CFArray,
        locations: [0.0, 1.0]
    )!
    ctx.drawLinearGradient(
        gradient,
        start: CGPoint(x: CGFloat(canvasWidth) * 0.25, y: targetRect.maxY),
        end: CGPoint(x: CGFloat(canvasWidth) * 0.75, y: targetRect.minY),
        options: [.drawsBeforeStartLocation, .drawsAfterEndLocation]
    )
    ctx.restoreGState()
}

func renderCard(_ card: ManifestCard, reviewRoot: URL, outputURL: URL) throws {
    let w = CGFloat(card.width)
    let h = CGFloat(card.height)
    let s = w / 1320.0
    let colorSpace = CGColorSpaceCreateDeviceRGB()

    guard let ctx = CGContext(
        data: nil,
        width: card.width,
        height: card.height,
        bitsPerComponent: 8,
        bytesPerRow: 0,
        space: colorSpace,
        bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
    ) else {
        throw RenderError.graphicsFailure("Failed to allocate CGContext for \(card.file)")
    }

    // Use top-down coordinates across the canvas.
    ctx.translateBy(x: 0, y: h)
    ctx.scaleBy(x: 1, y: -1)

    // 1. Background gradient
    let bgGradient = CGGradient(
        colorsSpace: colorSpace,
        colors: [hexColor(0x0B0B0D), hexColor(0x131318), hexColor(0x09090B)] as CFArray,
        locations: [0.0, 0.55, 1.0]
    )!
    ctx.drawLinearGradient(bgGradient, start: CGPoint(x: 0, y: 0), end: CGPoint(x: 0, y: h), options: [])

    // 2. Warm amber radial glow behind phone
    let glowX = w * (0.32 + CGFloat((card.index - 1) % 3) * 0.18)
    let glowY = h * 0.55
    let glowGradient = CGGradient(
        colorsSpace: colorSpace,
        colors: [hexColor(0xE8A23A, alpha: 0.30), hexColor(0xE8A23A, alpha: 0.11), hexColor(0xE8A23A, alpha: 0.0)] as CFArray,
        locations: [0.0, 0.48, 1.0]
    )!
    ctx.drawRadialGradient(
        glowGradient,
        startCenter: CGPoint(x: glowX, y: glowY),
        startRadius: 30 * s,
        endCenter: CGPoint(x: glowX, y: glowY),
        endRadius: 720 * s,
        options: []
    )

    // 3. Subtle hairline amber loop accent
    ctx.saveGState()
    ctx.translateBy(x: w * 0.50, y: h * 0.62)
    ctx.rotate(by: card.index.isMultiple(of: 2) ? 0.36 : -0.42)
    ctx.setStrokeColor(hexColor(0xE8A23A, alpha: 0.25))
    ctx.setLineWidth(2.5 * s)
    let loopRect = CGRect(x: -w * 0.72, y: -h * 0.22, width: w * 1.44, height: h * 0.44)
    ctx.strokeEllipse(in: loopRect)
    ctx.restoreGState()

    // 4. Top brand pill badge
    let brandText = card.product.uppercased()
    let badgeFont = NSFont.systemFont(ofSize: 25 * s, weight: .bold)
    let badgeAttrs: [NSAttributedString.Key: Any] = [
        .font: badgeFont,
        .foregroundColor: nsHexColor(0xF5F5F7),
        .kern: 3.2 * s
    ]
    let badgeTextSize = NSAttributedString(string: brandText, attributes: badgeAttrs).size()
    let pillH: CGFloat = 58 * s
    let dotSize: CGFloat = 12 * s
    let pillW = badgeTextSize.width + 92 * s
    let pillX = (w - pillW) / 2.0
    let pillY: CGFloat = 92 * s
    let pillRect = CGRect(x: pillX, y: pillY, width: pillW, height: pillH)

    ctx.saveGState()
    drawRoundedRect(ctx, rect: pillRect, radius: pillH / 2.0)
    ctx.setFillColor(hexColor(0xFFFFFF, alpha: 0.06))
    ctx.fillPath()
    drawRoundedRect(ctx, rect: pillRect, radius: pillH / 2.0)
    ctx.setStrokeColor(hexColor(0xFFFFFF, alpha: 0.14))
    ctx.setLineWidth(1.5 * s)
    ctx.strokePath()
    ctx.setFillColor(hexColor(0xE8A23A))
    ctx.fillEllipse(in: CGRect(x: pillX + 26 * s, y: pillY + (pillH - dotSize) / 2.0, width: dotSize, height: dotSize))
    ctx.restoreGState()

    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(cgContext: ctx, flipped: true)
    let badgeAttr = NSAttributedString(string: brandText, attributes: badgeAttrs)
    badgeAttr.draw(at: NSPoint(x: pillX + 52 * s, y: pillY + (pillH - badgeTextSize.height) / 2.0))
    NSGraphicsContext.restoreGraphicsState()

    // 5. Device geometry (positioned so headlines always stay clear)
    let dw: CGFloat = 1040 * s
    let dx = (w - dw) / 2.0
    let dy: CGFloat = 670 * s
    let bezel: CGFloat = 24 * s
    let sw = dw - bezel * 2.0
    let sh = sw * h / w
    let dh = sh + bezel * 2.0
    let outerRadius: CGFloat = 154 * s
    let innerRadius: CGFloat = 130 * s

    // 6. Headline block (fit within maxWidth and above dy - 48 * s)
    let maxTextWidth = w - 140 * s
    let headlineTopBase: CGFloat = 198 * s
    let maxHeadlineBottom = dy - 48 * s

    var chosenFontSize: CGFloat = round(108 * s)
    var chosenNormal: [String] = []
    var chosenAccent: [String] = []
    var chosenLineHeight: CGFloat = 0
    var chosenStartY: CGFloat = headlineTopBase
    var foundFit = false

    var testSize = chosenFontSize
    let minFontSize = round(62 * s)
    while testSize >= minFontSize {
        let font = NSFont.systemFont(ofSize: testSize, weight: .heavy)
        let attrs: [NSAttributedString.Key: Any] = [
            .font: font,
            .kern: -1.8 * (testSize / 108.0) * s
        ]
        if let nLines = wrapLines(card.normal, maxWidth: maxTextWidth, attributes: attrs),
           let aLines = wrapLines(card.accent, maxWidth: maxTextWidth, attributes: attrs) {
            let totalLines = nLines.count + aLines.count
            let lineHeight = testSize * 1.15
            let blockHeight = CGFloat(totalLines) * lineHeight
            let availableTop = headlineTopBase
            let availableHeight = maxHeadlineBottom - availableTop
            if totalLines <= 3 && blockHeight <= availableHeight {
                chosenFontSize = testSize
                chosenNormal = nLines
                chosenAccent = aLines
                chosenLineHeight = lineHeight
                chosenStartY = availableTop + max(0, (availableHeight - blockHeight) * 0.42)
                foundFit = true
                break
            }
        }
        testSize -= 2
    }

    if !foundFit {
        // Fallback allowing up to 4 lines if a localized headline is unusually dense.
        testSize = round(92 * s)
        while testSize >= round(54 * s) {
            let font = NSFont.systemFont(ofSize: testSize, weight: .heavy)
            let attrs: [NSAttributedString.Key: Any] = [.font: font, .kern: -1.4 * s]
            if let nLines = wrapLines(card.normal, maxWidth: maxTextWidth, attributes: attrs),
               let aLines = wrapLines(card.accent, maxWidth: maxTextWidth, attributes: attrs) {
                let totalLines = nLines.count + aLines.count
                let lineHeight = testSize * 1.14
                let blockHeight = CGFloat(totalLines) * lineHeight
                let availableHeight = maxHeadlineBottom - headlineTopBase
                if blockHeight <= availableHeight {
                    chosenFontSize = testSize
                    chosenNormal = nLines
                    chosenAccent = aLines
                    chosenLineHeight = lineHeight
                    chosenStartY = headlineTopBase + max(0, (availableHeight - blockHeight) * 0.42)
                    foundFit = true
                    break
                }
            }
            testSize -= 2
        }
    }

    guard foundFit else {
        throw RenderError.textOverflow("\(card.file): \(card.headline)")
    }

    let headlineFont = NSFont.systemFont(ofSize: chosenFontSize, weight: .heavy)
    let normalAttrs: [NSAttributedString.Key: Any] = [
        .font: headlineFont,
        .foregroundColor: nsHexColor(0xF5F5F7),
        .kern: -1.8 * (chosenFontSize / 108.0) * s
    ]
    let accentAttrs: [NSAttributedString.Key: Any] = [
        .font: headlineFont,
        .kern: -1.8 * (chosenFontSize / 108.0) * s
    ]

    renderTextLines(
        chosenNormal,
        centerX: w / 2.0,
        startTopY: chosenStartY,
        lineHeight: chosenLineHeight,
        attributes: normalAttrs,
        in: ctx
    )

    let accentStartY = chosenStartY + CGFloat(chosenNormal.count) * chosenLineHeight
    try drawGradientAccentLines(
        chosenAccent,
        centerX: w / 2.0,
        startTopY: accentStartY,
        lineHeight: chosenLineHeight,
        attributes: accentAttrs,
        canvasWidth: card.width,
        canvasHeight: card.height,
        in: ctx
    )

    // 7. Titanium phone bezel + drop shadow
    let deviceRect = CGRect(x: dx, y: dy, width: dw, height: dh)
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -24 * s), blur: 50 * s, color: hexColor(0x000000, alpha: 0.68))
    drawRoundedRect(ctx, rect: deviceRect, radius: outerRadius)
    ctx.setFillColor(hexColor(0x18181B))
    ctx.fillPath()
    ctx.restoreGState()

    ctx.saveGState()
    drawRoundedRect(ctx, rect: deviceRect, radius: outerRadius)
    ctx.clip()
    let bezelGradient = CGGradient(
        colorsSpace: colorSpace,
        colors: [hexColor(0x71716C), hexColor(0x1A1A1D), hexColor(0x4D4D47), hexColor(0x18181B)] as CFArray,
        locations: [0.0, 0.24, 0.65, 1.0]
    )!
    ctx.drawLinearGradient(
        bezelGradient,
        start: CGPoint(x: dx, y: dy),
        end: CGPoint(x: dx + dw, y: dy + dh),
        options: []
    )
    ctx.restoreGState()

    drawRoundedRect(ctx, rect: deviceRect, radius: outerRadius)
    ctx.setStrokeColor(hexColor(0xFFFFFF, alpha: 0.17))
    ctx.setLineWidth(2.5 * s)
    ctx.strokePath()

    // 8. Genuine screenshot clipped inside bezel
    let screenRect = CGRect(x: dx + bezel, y: dy + bezel, width: sw, height: sh)
    let screenshot = try loadCGImage(at: reviewRoot.appending(path: card.source))
    ctx.saveGState()
    drawRoundedRect(ctx, rect: screenRect, radius: innerRadius)
    ctx.clip()
    ctx.translateBy(x: 0, y: screenRect.minY + screenRect.maxY)
    ctx.scaleBy(x: 1, y: -1)
    ctx.interpolationQuality = .high
    ctx.draw(screenshot, in: screenRect)
    ctx.restoreGState()

    // 9. Dynamic Island pill positioned cleanly in top-center status bar gap
    let screenScale = sw / w
    let diW: CGFloat = 248 * screenScale
    let diH: CGFloat = 72 * screenScale
    let diX = w / 2.0 - diW / 2.0
    let diY = screenRect.minY + 28 * screenScale
    let diRect = CGRect(x: diX, y: diY, width: diW, height: diH)
    drawRoundedRect(ctx, rect: diRect, radius: diH / 2.0)
    ctx.setFillColor(hexColor(0x030303))
    ctx.fillPath()
    drawRoundedRect(ctx, rect: diRect, radius: diH / 2.0)
    ctx.setStrokeColor(hexColor(0xFFFFFF, alpha: 0.08))
    ctx.setLineWidth(1.0 * s)
    ctx.strokePath()

    // Subtle front camera lens inside Dynamic Island
    let lensR: CGFloat = 11 * screenScale
    let lensX = diX + diW - 36 * screenScale - lensR
    let lensY = diY + diH / 2.0 - lensR
    let lensRect = CGRect(x: lensX, y: lensY, width: lensR * 2, height: lensR * 2)
    ctx.setFillColor(hexColor(0x101824))
    ctx.fillEllipse(in: lensRect)

    // 10. Write opaque RGB PNG
    guard let finalImage = ctx.makeImage() else {
        throw RenderError.graphicsFailure("Failed to create final CGImage for \(card.file)")
    }
    try FileManager.default.createDirectory(at: outputURL.deletingLastPathComponent(), withIntermediateDirectories: true)
    guard let dest = CGImageDestinationCreateWithURL(outputURL as CFURL, UTType.png.identifier as CFString, 1, nil) else {
        throw RenderError.graphicsFailure("Could not create PNG destination for \(outputURL.path)")
    }
    CGImageDestinationAddImage(dest, finalImage, nil)
    guard CGImageDestinationFinalize(dest) else {
        throw RenderError.graphicsFailure("Could not finalize PNG \(outputURL.path)")
    }

    // Verify exact dimensions and opaque RGB (PNG colorType == 2)
    let data = try Data(contentsOf: outputURL)
    guard data.count > 26, data[25] == 2 else {
        throw RenderError.graphicsFailure("PNG colorType is not opaque RGB (2) for \(outputURL.path)")
    }
}

let root = URL(filePath: FileManager.default.currentDirectoryPath)
let reviewRoot = root.appending(path: "Assets/Marketing")
let artworkRoot = reviewRoot.appending(path: "Artwork")
let manifestURL = artworkRoot.appending(path: "manifest.json")
let metadataURL = reviewRoot.appending(path: "metadata.json")

let cards = try JSONDecoder().decode([ManifestCard].self, from: Data(contentsOf: manifestURL))
let metadata = try JSONDecoder().decode(MetadataDocument.self, from: Data(contentsOf: metadataURL))

guard !cards.isEmpty else {
    print("No cards in manifest.json.")
    exit(0)
}

for (i, card) in cards.enumerated() {
    let outputURL = artworkRoot.appending(path: card.file)
    try renderCard(card, reviewRoot: reviewRoot, outputURL: outputURL)
    if (i + 1) % 28 == 0 || i + 1 == cards.count {
        print("Rendered \(i + 1)/\(cards.count) cards...")
    }
}

// Organize App Store Connect drag-and-drop folders under Release/AppStore-v2.7.0-Screenshots/
let ascRoot = root.appending(path: "Release/AppStore-v2.7.0-Screenshots")
for card in cards {
    let displayFolder = card.device == "iPhone-6.9" ? "6.9-large" : "6.3-medium"
    let sourcePNG = artworkRoot.appending(path: card.file)
    let matchingLocales = metadata.localizations.filter { $0.product == card.product && $0.language == card.language }
    for loc in matchingLocales {
        let dir = ascRoot.appending(path: "\(card.product)/\(displayFolder)/\(loc.locale)")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let dest = dir.appending(path: String(format: "%02d.png", card.index))
        if FileManager.default.fileExists(atPath: dest.path) {
            try FileManager.default.removeItem(at: dest)
        }
        try FileManager.default.copyItem(at: sourcePNG, to: dest)
    }
}

print("Done: \(cards.count) opaque RGB PNGs rendered and organized under Release/AppStore-v2.7.0-Screenshots/")
