import Foundation
import CoreImage

// MARK: - Enums

public enum PixelFormat: String, CaseIterable {
    case png, jpeg, tiff, heic

    public var utType: String {
        switch self {
        case .png:  return "public.png"
        case .jpeg: return "public.jpeg"
        case .tiff: return "public.tiff"
        case .heic: return "public.heic"
        }
    }
}

public enum BlendMode: String, CaseIterable {
    case normal, multiply, screen, overlay, darken, lighten, colorDodge, colorBurn
    case softLight, hardLight, difference, exclusion
    case hue, saturation, color, luminosity
}

public enum ResizeMode: String {
    case fit, fill, stretch
}

// MARK: - Structs

public struct CropRegion {
    public let x: Double
    public let y: Double
    public let width: Double
    public let height: Double

    public init(x: Double, y: Double, width: Double, height: Double) {
        self.x = x; self.y = y; self.width = width; self.height = height
    }

    public var cgRect: CGRect {
        CGRect(x: x, y: y, width: width, height: height)
    }
}

public struct ColorAdjustment {
    public var brightness: Double?
    public var contrast: Double?
    public var saturation: Double?
    public var hueRotation: Double?
    public var temperature: Double?
    public var tint: Double?
    public var exposure: Double?
    public var gamma: Double?
    public var vibrance: Double?
    public var highlights: Double?
    public var shadows: Double?

    public init() {}
}

public struct ImageInfo {
    public let width: Int
    public let height: Int
    public let format: String?
    public let colorSpace: String?
    public let hasAlpha: Bool
    public let fileSize: Int64?
}

// MARK: - Filter Descriptor

public struct FilterDescriptor {
    public let name: String
    public let parameters: [String: Any]

    public init(name: String, parameters: [String: Any] = [:]) {
        self.name = name
        self.parameters = parameters
    }
}

// MARK: - Errors

public enum PixelError: Error, LocalizedError {
    case documentNotFound(String)
    case fileNotFound(String)
    case invalidImage(String)
    case invalidArgument(String)
    case exportFailed(String)
    case filterNotFound(String)
    case noSavePath
    case unsupportedFormat(String)

    public var errorDescription: String? {
        switch self {
        case .documentNotFound(let id): return "Document not found: \(id)"
        case .fileNotFound(let path): return "File not found: \(path)"
        case .invalidImage(let msg): return "Invalid image: \(msg)"
        case .invalidArgument(let msg): return "Invalid argument: \(msg)"
        case .exportFailed(let msg): return "Export failed: \(msg)"
        case .filterNotFound(let name): return "Filter not found: \(name)"
        case .noSavePath: return "No save path specified"
        case .unsupportedFormat(let fmt): return "Unsupported format: \(fmt)"
        }
    }
}
