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

struct BannerSpec {
    let placement: String
    let width: Int
    let height: Int
    let textX: CGFloat
    let textMaxWidth: CGFloat
    let safeTop: CGFloat
    let safeBottom: CGFloat
    let maxFontSize: CGFloat
    let minFontSize: CGFloat
    let pillHeight: CGFloat
    let pillFontSize: CGFloat
    let pillGap: CGFloat
    let deviceWidth: CGFloat
    let deviceX: CGFloat
    let deviceY: CGFloat
    let bezel: CGFloat
    let outerRadius: CGFloat
    let innerRadius: CGFloat
    let glowCenterX: CGFloat
    let glowCenterY: CGFloat
    let glowRadius: CGFloat
    let ellipseLineWidth: CGFloat

    static let header = BannerSpec(
        placement: "Header",
        width: 3840,
        height: 1646,
        textX: 580,
        textMaxWidth: 1520,
        safeTop: 380,
        safeBottom: 1280,
        maxFontSize: 168,
        minFontSize: 96,
        pillHeight: 68,
        pillFontSize: 28,
        pillGap: 48,
        deviceWidth: 960,
        deviceX: 2280,
        deviceY: 210,
        bezel: 24,
        outerRadius: 142,
        innerRadius: 118,
        glowCenterX: 2760,
        glowCenterY: 820,
        glowRadius: 1250,
        ellipseLineWidth: 3.5
    )

    static let search = BannerSpec(
        placement: "Search",
        width: 1920,
        height: 1280,
        textX: 160,
        textMaxWidth: 880,
        safeTop: 260,
        safeBottom: 1020,
        maxFontSize: 104,
        minFontSize: 64,
        pillHeight: 52,
        pillFontSize: 22,
        pillGap: 36,
        deviceWidth: 620,
        deviceX: 1140,
        deviceY: 140,
        bezel: 16,
        outerRadius: 92,
        innerRadius: 76,
        glowCenterX: 1450,
        glowCenterY: 640,
        glowRadius: 820,
        ellipseLineWidth: 2.5
    )
}

enum CreativeError: Error, CustomStringConvertible {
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
    var lines: [String] = []
    var current = ""
    for ch in Array(text) {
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
        throw CreativeError.missingFile(url.path)
    }
    return image
}

func drawRoundedRect(_ ctx: CGContext, rect: CGRect, radius: CGFloat) {
    ctx.addPath(CGPath(roundedRect: rect, cornerWidth: radius, cornerHeight: radius, transform: nil))
}

func drawLeftLines(
    _ lines: [String],
    x: CGFloat,
    startTopY: CGFloat,
    lineHeight: CGFloat,
    attributes: [NSAttributedString.Key: Any],
    in ctx: CGContext
) {
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(cgContext: ctx, flipped: true)
    for (i, line) in lines.enumerated() {
        let attr = NSAttributedString(string: line, attributes: attributes)
        attr.draw(at: NSPoint(x: x, y: startTopY + CGFloat(i) * lineHeight))
    }
    NSGraphicsContext.restoreGraphicsState()
}

func drawGradientAccentLeftLines(
    _ lines: [String],
    x: CGFloat,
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
        throw CreativeError.graphicsFailure("Could not create mask context")
    }
    maskCtx.setFillColor(gray: 0.0, alpha: 1.0)
    maskCtx.fill(CGRect(x: 0, y: 0, width: canvasWidth, height: maskHeight))
    maskCtx.translateBy(x: 0, y: CGFloat(maskHeight))
    maskCtx.scaleBy(x: 1, y: -1)

    var whiteAttrs = attributes
    whiteAttrs[.foregroundColor] = NSColor.white
    drawLeftLines(
        lines,
        x: x,
        startTopY: startTopY - originY,
        lineHeight: lineHeight,
        attributes: whiteAttrs,
        in: maskCtx
    )

    guard let maskImage = maskCtx.makeImage() else {
        throw CreativeError.graphicsFailure("Could not create mask image")
    }

    let targetRect = CGRect(x: 0, y: originY, width: CGFloat(canvasWidth), height: CGFloat(maskHeight))
    ctx.saveGState()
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
        start: CGPoint(x: x, y: targetRect.maxY),
        end: CGPoint(x: x + 900, y: targetRect.minY),
        options: [.drawsBeforeStartLocation, .drawsAfterEndLocation]
    )
    ctx.restoreGState()
}

func fitHeadline(
    normal: String,
    accent: String,
    spec: BannerSpec
) throws -> (fontSize: CGFloat, lineHeight: CGFloat, normalLines: [String], accentLines: [String]) {
    let availableHeadlineHeight = spec.safeBottom - spec.safeTop - spec.pillHeight - spec.pillGap
    for maxLines in [3, 4] {
        var size = spec.maxFontSize
        while size >= spec.minFontSize {
            let font = NSFont.systemFont(ofSize: size, weight: .heavy)
            let kern = -2.2 * (size / 168.0)
            let attrs: [NSAttributedString.Key: Any] = [.font: font, .kern: kern]
            if let nLines = wrapLines(normal, maxWidth: spec.textMaxWidth, attributes: attrs),
               let aLines = wrapLines(accent, maxWidth: spec.textMaxWidth, attributes: attrs) {
                let totalLines = nLines.count + aLines.count
                let lineHeight = size * 1.13
                if totalLines <= maxLines && CGFloat(totalLines) * lineHeight <= availableHeadlineHeight {
                    return (size, lineHeight, nLines, aLines)
                }
            }
            size -= 2
        }
    }
    throw CreativeError.textOverflow("\(spec.placement): \(normal) \(accent)")
}

func drawBackground(_ ctx: CGContext, spec: BannerSpec) {
    let w = CGFloat(spec.width)
    let h = CGFloat(spec.height)
    let colorSpace = CGColorSpaceCreateDeviceRGB()

    let bgGradient = CGGradient(
        colorsSpace: colorSpace,
        colors: [hexColor(0x0B0B0D), hexColor(0x131318), hexColor(0x09090B)] as CFArray,
        locations: [0.0, 0.55, 1.0]
    )!
    ctx.drawLinearGradient(bgGradient, start: CGPoint(x: 0, y: 0), end: CGPoint(x: 0, y: h), options: [])

    let glowGradient = CGGradient(
        colorsSpace: colorSpace,
        colors: [hexColor(0xE8A23A, alpha: 0.32), hexColor(0xE8A23A, alpha: 0.11), hexColor(0xE8A23A, alpha: 0.0)] as CFArray,
        locations: [0.0, 0.48, 1.0]
    )!
    ctx.drawRadialGradient(
        glowGradient,
        startCenter: CGPoint(x: spec.glowCenterX, y: spec.glowCenterY),
        startRadius: 40,
        endCenter: CGPoint(x: spec.glowCenterX, y: spec.glowCenterY),
        endRadius: spec.glowRadius,
        options: []
    )

    ctx.saveGState()
    ctx.translateBy(x: w * 0.72, y: h * 0.80)
    ctx.rotate(by: -0.45)
    ctx.setStrokeColor(hexColor(0xE8A23A, alpha: 0.25))
    ctx.setLineWidth(spec.ellipseLineWidth)
    ctx.strokeEllipse(in: CGRect(x: -w * 0.34, y: -h * 0.78, width: w * 0.68, height: h * 1.56))
    ctx.restoreGState()
}

func drawDevice(
    _ ctx: CGContext,
    screenshot: CGImage,
    spec: BannerSpec
) {
    let colorSpace = CGColorSpaceCreateDeviceRGB()
    let sw = spec.deviceWidth - spec.bezel * 2.0
    let sh = sw * 2868.0 / 1320.0
    let dh = sh + spec.bezel * 2.0
    let deviceRect = CGRect(x: spec.deviceX, y: spec.deviceY, width: spec.deviceWidth, height: dh)

    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -24), blur: 52, color: hexColor(0x000000, alpha: 0.68))
    drawRoundedRect(ctx, rect: deviceRect, radius: spec.outerRadius)
    ctx.setFillColor(hexColor(0x18181B))
    ctx.fillPath()
    ctx.restoreGState()

    ctx.saveGState()
    drawRoundedRect(ctx, rect: deviceRect, radius: spec.outerRadius)
    ctx.clip()
    let bezelGradient = CGGradient(
        colorsSpace: colorSpace,
        colors: [hexColor(0x71716C), hexColor(0x1A1A1D), hexColor(0x4D4D47), hexColor(0x18181B)] as CFArray,
        locations: [0.0, 0.24, 0.65, 1.0]
    )!
    ctx.drawLinearGradient(
        bezelGradient,
        start: CGPoint(x: spec.deviceX, y: spec.deviceY),
        end: CGPoint(x: spec.deviceX + spec.deviceWidth, y: spec.deviceY + dh),
        options: []
    )
    ctx.restoreGState()

    drawRoundedRect(ctx, rect: deviceRect, radius: spec.outerRadius)
    ctx.setStrokeColor(hexColor(0xFFFFFF, alpha: 0.17))
    ctx.setLineWidth(2.5)
    ctx.strokePath()

    let screenRect = CGRect(x: spec.deviceX + spec.bezel, y: spec.deviceY + spec.bezel, width: sw, height: sh)
    ctx.saveGState()
    drawRoundedRect(ctx, rect: screenRect, radius: spec.innerRadius)
    ctx.clip()
    ctx.translateBy(x: 0, y: screenRect.minY + screenRect.maxY)
    ctx.scaleBy(x: 1, y: -1)
    ctx.interpolationQuality = .high
    ctx.draw(screenshot, in: screenRect)
    ctx.restoreGState()

    let screenScale = sw / 1320.0
    let diW: CGFloat = 248.0 * screenScale
    let diH: CGFloat = 72.0 * screenScale
    let diX = screenRect.midX - diW / 2.0
    let diY = screenRect.minY + 28.0 * screenScale
    let diRect = CGRect(x: diX, y: diY, width: diW, height: diH)
    drawRoundedRect(ctx, rect: diRect, radius: diH / 2.0)
    ctx.setFillColor(hexColor(0x030303))
    ctx.fillPath()
    drawRoundedRect(ctx, rect: diRect, radius: diH / 2.0)
    ctx.setStrokeColor(hexColor(0xFFFFFF, alpha: 0.08))
    ctx.setLineWidth(1.0)
    ctx.strokePath()

    let lensR: CGFloat = 11.0 * screenScale
    let lensX = diX + diW - 36.0 * screenScale - lensR
    let lensY = diY + diH / 2.0 - lensR
    ctx.setFillColor(hexColor(0x101824))
    ctx.fillEllipse(in: CGRect(x: lensX, y: lensY, width: lensR * 2, height: lensR * 2))
}

func renderBanner(
    card: ManifestCard,
    spec: BannerSpec,
    reviewRoot: URL,
    outputURL: URL
) throws {
    guard let ctx = CGContext(
        data: nil,
        width: spec.width,
        height: spec.height,
        bitsPerComponent: 8,
        bytesPerRow: 0,
        space: CGColorSpaceCreateDeviceRGB(),
        bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
    ) else {
        throw CreativeError.graphicsFailure("Failed to allocate CGContext")
    }

    ctx.translateBy(x: 0, y: CGFloat(spec.height))
    ctx.scaleBy(x: 1, y: -1)

    drawBackground(ctx, spec: spec)

    let fitted = try fitHeadline(normal: card.normal, accent: card.accent, spec: spec)
    let totalLines = fitted.normalLines.count + fitted.accentLines.count
    let blockHeight = spec.pillHeight + spec.pillGap + CGFloat(totalLines) * fitted.lineHeight
    let startY = spec.safeTop + max(0, (spec.safeBottom - spec.safeTop - blockHeight) / 2.0)

    let brandText = card.product.uppercased()
    let pillScale = spec.pillHeight / 58.0
    let badgeAttrs: [NSAttributedString.Key: Any] = [
        .font: NSFont.systemFont(ofSize: spec.pillFontSize, weight: .bold),
        .foregroundColor: nsHexColor(0xF5F5F7),
        .kern: 3.2 * pillScale
    ]
    let badgeSize = NSAttributedString(string: brandText, attributes: badgeAttrs).size()
    let pillW = badgeSize.width + 92 * pillScale
    let pillRect = CGRect(x: spec.textX, y: startY, width: pillW, height: spec.pillHeight)
    let dotSize = 12 * pillScale

    drawRoundedRect(ctx, rect: pillRect, radius: spec.pillHeight / 2.0)
    ctx.setFillColor(hexColor(0xFFFFFF, alpha: 0.06))
    ctx.fillPath()
    drawRoundedRect(ctx, rect: pillRect, radius: spec.pillHeight / 2.0)
    ctx.setStrokeColor(hexColor(0xFFFFFF, alpha: 0.14))
    ctx.setLineWidth(1.5)
    ctx.strokePath()
    ctx.setFillColor(hexColor(0xE8A23A))
    ctx.fillEllipse(in: CGRect(x: spec.textX + 26 * pillScale, y: startY + (spec.pillHeight - dotSize) / 2.0, width: dotSize, height: dotSize))

    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(cgContext: ctx, flipped: true)
    NSAttributedString(string: brandText, attributes: badgeAttrs)
        .draw(at: NSPoint(x: spec.textX + 52 * pillScale, y: startY + (spec.pillHeight - badgeSize.height) / 2.0))
    NSGraphicsContext.restoreGraphicsState()

    let headlineTop = startY + spec.pillHeight + spec.pillGap
    let kern = -2.2 * (fitted.fontSize / 168.0)
    let headlineFont = NSFont.systemFont(ofSize: fitted.fontSize, weight: .heavy)
    let normalAttrs: [NSAttributedString.Key: Any] = [
        .font: headlineFont,
        .foregroundColor: nsHexColor(0xF5F5F7),
        .kern: kern
    ]
    let accentAttrs: [NSAttributedString.Key: Any] = [.font: headlineFont, .kern: kern]

    drawLeftLines(
        fitted.normalLines,
        x: spec.textX,
        startTopY: headlineTop,
        lineHeight: fitted.lineHeight,
        attributes: normalAttrs,
        in: ctx
    )
    try drawGradientAccentLeftLines(
        fitted.accentLines,
        x: spec.textX,
        startTopY: headlineTop + CGFloat(fitted.normalLines.count) * fitted.lineHeight,
        lineHeight: fitted.lineHeight,
        attributes: accentAttrs,
        canvasWidth: spec.width,
        canvasHeight: spec.height,
        in: ctx
    )

    let screenshot = try loadCGImage(at: reviewRoot.appending(path: card.source))
    drawDevice(ctx, screenshot: screenshot, spec: spec)

    guard let finalImage = ctx.makeImage() else {
        throw CreativeError.graphicsFailure("Failed to create final CGImage")
    }
    try FileManager.default.createDirectory(at: outputURL.deletingLastPathComponent(), withIntermediateDirectories: true)
    guard let dest = CGImageDestinationCreateWithURL(outputURL as CFURL, UTType.png.identifier as CFString, 1, nil) else {
        throw CreativeError.graphicsFailure("Could not create PNG destination for \(outputURL.path)")
    }
    CGImageDestinationAddImage(dest, finalImage, nil)
    guard CGImageDestinationFinalize(dest) else {
        throw CreativeError.graphicsFailure("Could not finalize PNG \(outputURL.path)")
    }
    let data = try Data(contentsOf: outputURL)
    guard data.count > 26, data[25] == 2 else {
        throw CreativeError.graphicsFailure("PNG colorType is not opaque RGB (2) for \(outputURL.path)")
    }
}

let root = URL(filePath: FileManager.default.currentDirectoryPath)
let reviewRoot = root.appending(path: "Assets/Marketing")
let artworkRoot = reviewRoot.appending(path: "Artwork")
let creativeRoot = artworkRoot.appending(path: "Creative")
let manifestCards = try JSONDecoder().decode([ManifestCard].self, from: Data(contentsOf: artworkRoot.appending(path: "manifest.json")))
let metadata = try JSONDecoder().decode(MetadataDocument.self, from: Data(contentsOf: reviewRoot.appending(path: "metadata.json")))

let primaryCards = manifestCards.filter { $0.device == "iPhone-6.9" && $0.index == 1 }
guard !primaryCards.isEmpty else {
    throw CreativeError.missingFile("No iPhone-6.9 index 1 cards found in manifest.json")
}

let ascRoot = root.appending(path: "Release/AppStore-v2.7.0-Headers")
var count = 0
for card in primaryCards {
    let matchingLocales = metadata.localizations.filter { $0.product == card.product && $0.language == card.language }
    for spec in [BannerSpec.header, BannerSpec.search] {
        let filename = "\(card.product)-\(card.language)-\(spec.placement).png"
        let creativeURL = creativeRoot.appending(path: filename)
        try renderBanner(card: card, spec: spec, reviewRoot: reviewRoot, outputURL: creativeURL)
        count += 1
        for loc in matchingLocales {
            let dir = ascRoot.appending(path: "\(card.product)/\(loc.locale)")
            try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
            let dest = dir.appending(path: "\(spec.placement).png")
            if FileManager.default.fileExists(atPath: dest.path) {
                try FileManager.default.removeItem(at: dest)
            }
            try FileManager.default.copyItem(at: creativeURL, to: dest)
        }
    }
}
print("Done: \(count) opaque RGB creative PNGs rendered and organized under Release/AppStore-v2.7.0-Headers/")
