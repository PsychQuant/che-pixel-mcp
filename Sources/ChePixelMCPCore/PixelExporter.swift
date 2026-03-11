import Foundation
import CoreImage

#if canImport(AppKit)
import AppKit
#endif

public struct PixelExporter {

    public static func export(document: PixelDocument, to path: String, format: PixelFormat, quality: Double = 0.9) throws {
        guard let cgImage = document.renderCGImage() else {
            throw PixelError.exportFailed("Failed to render CGImage")
        }

        let url = URL(fileURLWithPath: path)

        #if canImport(AppKit)
        switch format {
        case .png:
            try exportPNG(cgImage: cgImage, to: url)
        case .jpeg:
            try exportJPEG(cgImage: cgImage, to: url, quality: quality)
        case .tiff:
            try exportTIFF(cgImage: cgImage, to: url)
        case .heic:
            try exportHEIC(cgImage: cgImage, to: url, quality: quality)
        }
        #else
        throw PixelError.exportFailed("Export requires macOS (AppKit)")
        #endif
    }

    public static func exportData(document: PixelDocument, format: PixelFormat, quality: Double = 0.9) throws -> Data {
        guard let cgImage = document.renderCGImage() else {
            throw PixelError.exportFailed("Failed to render CGImage")
        }

        #if canImport(AppKit)
        let rep = NSBitmapImageRep(cgImage: cgImage)

        switch format {
        case .png:
            guard let data = rep.representation(using: .png, properties: [:]) else {
                throw PixelError.exportFailed("PNG encoding failed")
            }
            return data
        case .jpeg:
            guard let data = rep.representation(using: .jpeg, properties: [.compressionFactor: quality]) else {
                throw PixelError.exportFailed("JPEG encoding failed")
            }
            return data
        case .tiff:
            guard let data = rep.representation(using: .tiff, properties: [:]) else {
                throw PixelError.exportFailed("TIFF encoding failed")
            }
            return data
        case .heic:
            return try encodeHEIC(cgImage: cgImage, quality: quality)
        }
        #else
        throw PixelError.exportFailed("Export requires macOS (AppKit)")
        #endif
    }

    public static func preview(document: PixelDocument, maxDimension: Int = 512) throws -> String {
        let w = document.width
        let h = document.height
        let scale = min(Double(maxDimension) / Double(w), Double(maxDimension) / Double(h), 1.0)

        var doc = document
        if scale < 1.0 {
            let previewDoc = PixelDocument(ciImage: document.image)
            previewDoc.resize(width: Int(Double(w) * scale), height: Int(Double(h) * scale))
            doc = previewDoc
        }

        let data = try exportData(document: doc, format: .png)
        return data.base64EncodedString()
    }

    // MARK: - Private Export Helpers

    #if canImport(AppKit)
    private static func exportPNG(cgImage: CGImage, to url: URL) throws {
        let rep = NSBitmapImageRep(cgImage: cgImage)
        guard let data = rep.representation(using: .png, properties: [:]) else {
            throw PixelError.exportFailed("PNG encoding failed")
        }
        try data.write(to: url)
    }

    private static func exportJPEG(cgImage: CGImage, to url: URL, quality: Double) throws {
        let rep = NSBitmapImageRep(cgImage: cgImage)
        guard let data = rep.representation(using: .jpeg, properties: [.compressionFactor: quality]) else {
            throw PixelError.exportFailed("JPEG encoding failed")
        }
        try data.write(to: url)
    }

    private static func exportTIFF(cgImage: CGImage, to url: URL) throws {
        let rep = NSBitmapImageRep(cgImage: cgImage)
        guard let data = rep.representation(using: .tiff, properties: [:]) else {
            throw PixelError.exportFailed("TIFF encoding failed")
        }
        try data.write(to: url)
    }

    private static func exportHEIC(cgImage: CGImage, to url: URL, quality: Double) throws {
        let data = try encodeHEIC(cgImage: cgImage, quality: quality)
        try data.write(to: url)
    }

    private static func encodeHEIC(cgImage: CGImage, quality: Double) throws -> Data {
        let data = NSMutableData()
        guard let dest = CGImageDestinationCreateWithData(data, "public.heic" as CFString, 1, nil) else {
            throw PixelError.exportFailed("HEIC destination creation failed")
        }
        let options: [CFString: Any] = [kCGImageDestinationLossyCompressionQuality: quality]
        CGImageDestinationAddImage(dest, cgImage, options as CFDictionary)
        guard CGImageDestinationFinalize(dest) else {
            throw PixelError.exportFailed("HEIC encoding failed")
        }
        return data as Data
    }
    #endif

    // MARK: - Image Info from File

    public static func imageInfo(at path: String) throws -> ImageInfo {
        guard FileManager.default.fileExists(atPath: path) else {
            throw PixelError.fileNotFound(path)
        }
        let url = URL(fileURLWithPath: path)
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              let props = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any] else {
            throw PixelError.invalidImage("Cannot read image properties at \(path)")
        }

        let width = props[kCGImagePropertyPixelWidth] as? Int ?? 0
        let height = props[kCGImagePropertyPixelHeight] as? Int ?? 0
        let hasAlpha = props[kCGImagePropertyHasAlpha] as? Bool ?? false
        let colorSpace = (props[kCGImagePropertyColorModel] as? String) ?? "unknown"

        let attrs = try FileManager.default.attributesOfItem(atPath: path)
        let fileSize = attrs[.size] as? Int64

        let ext = url.pathExtension.lowercased()

        return ImageInfo(
            width: width,
            height: height,
            format: ext,
            colorSpace: colorSpace,
            hasAlpha: hasAlpha,
            fileSize: fileSize
        )
    }

    // MARK: - List Available Filters

    public static func listCoreImageFilters(category: String? = nil) -> [String] {
        if let cat = category {
            return CIFilter.filterNames(inCategory: cat).sorted()
        }
        return CIFilter.filterNames(inCategory: nil).sorted()
    }

    public static func filterInfo(_ name: String) -> [String: Any]? {
        guard let filter = CIFilter(name: name) else { return nil }
        return [
            "name": name,
            "inputKeys": filter.inputKeys,
            "outputKeys": filter.outputKeys,
            "attributes": filter.attributes.mapValues { "\($0)" }
        ]
    }
}
