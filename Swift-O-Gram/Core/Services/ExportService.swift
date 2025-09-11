// !ai review
import Foundation
import AppKit
import AVFoundation

public enum ExportPreset: String, CaseIterable, Identifiable {
    case square1080
    case portrait1080x1350
    public var id: String { rawValue }
    public var size: NSSize {
        switch self {
        case .square1080: return NSSize(width: 1080, height: 1080)
        case .portrait1080x1350: return NSSize(width: 1080, height: 1350)
        }
    }
}

public enum ExportError: Error { case invalidImage }

public struct ExportService {
    public init() {}
    public func exportJPEG(_ imageData: Data, preset: ExportPreset, quality: CGFloat = 0.85) throws -> Data {
        guard let img = NSImage(data: imageData) else { throw ExportError.invalidImage }
        let newImg = NSImage(size: preset.size)
        newImg.lockFocus()
        NSColor.black.setFill()
        NSBezierPath(rect: NSRect(origin: .zero, size: preset.size)).fill()
        let srcRect = NSRect(origin: .zero, size: img.size)
        let dstRect = AVMakeRect(aspectRatio: img.size, insideRect: NSRect(origin: .zero, size: preset.size))
        img.draw(in: dstRect, from: srcRect, operation: .sourceOver, fraction: 1)
        newImg.unlockFocus()
        #if os(macOS)
        guard let tiff = newImg.tiffRepresentation,
        #else
        guard let tiff = newImg.pngData(),
        #endif
              let rep = NSBitmapImageRep(data: tiff),
              let jpeg = rep.representation(using: .jpeg, properties: [.compressionFactor: quality]) else {
            throw ExportError.invalidImage
        }
        return jpeg
    }
}
