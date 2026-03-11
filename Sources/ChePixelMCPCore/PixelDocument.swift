import Foundation
import CoreImage
#if canImport(AppKit)
import AppKit
#endif

public class PixelDocument {
    private var currentImage: CIImage
    private let ciContext: CIContext
    public private(set) var originalWidth: Int
    public private(set) var originalHeight: Int
    private var history: [CIImage] = []
    private let maxHistory = 20

    // MARK: - Init

    public init(fromFile path: String) throws {
        guard FileManager.default.fileExists(atPath: path) else {
            throw PixelError.fileNotFound(path)
        }
        let url = URL(fileURLWithPath: path)
        guard let image = CIImage(contentsOf: url) else {
            throw PixelError.invalidImage("Cannot load image at \(path)")
        }
        self.currentImage = image
        self.ciContext = CIContext(options: [.useSoftwareRenderer: false])
        let extent = image.extent
        self.originalWidth = Int(extent.width)
        self.originalHeight = Int(extent.height)
    }

    public init(width: Int, height: Int, color: CIColor = CIColor.clear) {
        let colorImage = CIImage(color: color).cropped(to: CGRect(x: 0, y: 0, width: width, height: height))
        self.currentImage = colorImage
        self.ciContext = CIContext(options: [.useSoftwareRenderer: false])
        self.originalWidth = width
        self.originalHeight = height
    }

    public init(ciImage: CIImage) {
        self.currentImage = ciImage
        self.ciContext = CIContext(options: [.useSoftwareRenderer: false])
        let extent = ciImage.extent
        self.originalWidth = Int(extent.width)
        self.originalHeight = Int(extent.height)
    }

    // MARK: - Pipeline Access

    public var image: CIImage { currentImage }

    public var width: Int { Int(currentImage.extent.width) }
    public var height: Int { Int(currentImage.extent.height) }

    public var info: ImageInfo {
        let extent = currentImage.extent
        return ImageInfo(
            width: Int(extent.width),
            height: Int(extent.height),
            format: nil,
            colorSpace: currentImage.colorSpace?.name as String? ?? "unknown",
            hasAlpha: true,
            fileSize: nil
        )
    }

    // MARK: - History

    private func pushHistory() {
        history.append(currentImage)
        if history.count > maxHistory { history.removeFirst() }
    }

    public func undo() -> Bool {
        guard let prev = history.popLast() else { return false }
        currentImage = prev
        return true
    }

    public var canUndo: Bool { !history.isEmpty }

    // MARK: - Filters

    public func applyFilter(_ name: String, parameters: [String: Any] = [:]) throws {
        guard let filter = CIFilter(name: name) else {
            throw PixelError.filterNotFound(name)
        }
        pushHistory()
        filter.setDefaults()
        filter.setValue(currentImage, forKey: kCIInputImageKey)
        for (key, value) in parameters {
            filter.setValue(value, forKey: key)
        }
        guard let output = filter.outputImage else {
            _ = history.popLast()
            throw PixelError.exportFailed("Filter \(name) produced no output")
        }
        currentImage = output
    }

    public func applyFilterChain(_ filters: [FilterDescriptor]) throws {
        pushHistory()
        var img = currentImage
        for desc in filters {
            guard let filter = CIFilter(name: desc.name) else {
                _ = history.popLast()
                throw PixelError.filterNotFound(desc.name)
            }
            filter.setDefaults()
            filter.setValue(img, forKey: kCIInputImageKey)
            for (key, value) in desc.parameters {
                filter.setValue(value, forKey: key)
            }
            guard let output = filter.outputImage else {
                _ = history.popLast()
                throw PixelError.exportFailed("Filter \(desc.name) produced no output")
            }
            img = output
        }
        currentImage = img
    }

    // MARK: - Blur

    public func gaussianBlur(radius: Double) throws {
        try applyFilter("CIGaussianBlur", parameters: ["inputRadius": radius])
        // Clamp to original extent after blur (blur expands)
        currentImage = currentImage.cropped(to: CGRect(x: 0, y: 0,
            width: CGFloat(width), height: CGFloat(height)))
    }

    public func motionBlur(radius: Double, angle: Double) throws {
        try applyFilter("CIMotionBlur", parameters: [
            "inputRadius": radius, "inputAngle": angle
        ])
    }

    public func zoomBlur(center: CGPoint? = nil, amount: Double) throws {
        let c = center ?? CGPoint(x: CGFloat(width) / 2, y: CGFloat(height) / 2)
        try applyFilter("CIZoomBlur", parameters: [
            "inputCenter": CIVector(cgPoint: c), "inputAmount": amount
        ])
    }

    // MARK: - Sharpen

    public func sharpen(sharpness: Double = 0.4, radius: Double = 1.69) throws {
        try applyFilter("CISharpenLuminance", parameters: [
            "inputSharpness": sharpness, "inputRadius": radius
        ])
    }

    public func unsharpMask(radius: Double = 2.5, intensity: Double = 0.5) throws {
        try applyFilter("CIUnsharpMask", parameters: [
            "inputRadius": radius, "inputIntensity": intensity
        ])
    }

    // MARK: - Color Adjustments

    public func adjustColors(_ adj: ColorAdjustment) throws {
        pushHistory()
        var img = currentImage

        if let b = adj.brightness, let c = adj.contrast, let s = adj.saturation {
            if let f = CIFilter(name: "CIColorControls") {
                f.setValue(img, forKey: kCIInputImageKey)
                f.setValue(b, forKey: "inputBrightness")
                f.setValue(c, forKey: "inputContrast")
                f.setValue(s, forKey: "inputSaturation")
                if let o = f.outputImage { img = o }
            }
        } else {
            if let b = adj.brightness {
                if let f = CIFilter(name: "CIColorControls") {
                    f.setValue(img, forKey: kCIInputImageKey)
                    f.setValue(b, forKey: "inputBrightness")
                    if let o = f.outputImage { img = o }
                }
            }
            if let c = adj.contrast {
                if let f = CIFilter(name: "CIColorControls") {
                    f.setValue(img, forKey: kCIInputImageKey)
                    f.setValue(c, forKey: "inputContrast")
                    if let o = f.outputImage { img = o }
                }
            }
            if let s = adj.saturation {
                if let f = CIFilter(name: "CIColorControls") {
                    f.setValue(img, forKey: kCIInputImageKey)
                    f.setValue(s, forKey: "inputSaturation")
                    if let o = f.outputImage { img = o }
                }
            }
        }

        if let h = adj.hueRotation {
            if let f = CIFilter(name: "CIHueAdjust") {
                f.setValue(img, forKey: kCIInputImageKey)
                f.setValue(h, forKey: "inputAngle")
                if let o = f.outputImage { img = o }
            }
        }

        if let temp = adj.temperature, let tint = adj.tint {
            if let f = CIFilter(name: "CITemperatureAndTint") {
                f.setValue(img, forKey: kCIInputImageKey)
                f.setValue(CIVector(x: CGFloat(temp), y: 0), forKey: "inputNeutral")
                f.setValue(CIVector(x: CGFloat(tint), y: 0), forKey: "inputTargetNeutral")
                if let o = f.outputImage { img = o }
            }
        }

        if let e = adj.exposure {
            if let f = CIFilter(name: "CIExposureAdjust") {
                f.setValue(img, forKey: kCIInputImageKey)
                f.setValue(e, forKey: "inputEV")
                if let o = f.outputImage { img = o }
            }
        }

        if let g = adj.gamma {
            if let f = CIFilter(name: "CIGammaAdjust") {
                f.setValue(img, forKey: kCIInputImageKey)
                f.setValue(g, forKey: "inputPower")
                if let o = f.outputImage { img = o }
            }
        }

        if let v = adj.vibrance {
            if let f = CIFilter(name: "CIVibrance") {
                f.setValue(img, forKey: kCIInputImageKey)
                f.setValue(v, forKey: "inputAmount")
                if let o = f.outputImage { img = o }
            }
        }

        if let hi = adj.highlights, let sh = adj.shadows {
            if let f = CIFilter(name: "CIHighlightShadowAdjust") {
                f.setValue(img, forKey: kCIInputImageKey)
                f.setValue(hi, forKey: "inputHighlightAmount")
                f.setValue(sh, forKey: "inputShadowAmount")
                if let o = f.outputImage { img = o }
            }
        }

        currentImage = img
    }

    // MARK: - Region Operations

    public func crop(_ region: CropRegion) {
        pushHistory()
        currentImage = currentImage.cropped(to: region.cgRect)
            .transformed(by: .init(translationX: -CGFloat(region.x), y: -CGFloat(region.y)))
    }

    public func resize(width newW: Int, height newH: Int, mode: ResizeMode = .fit) {
        pushHistory()
        let curW = CGFloat(width)
        let curH = CGFloat(height)
        let targetW = CGFloat(newW)
        let targetH = CGFloat(newH)

        var scaleX: CGFloat
        var scaleY: CGFloat

        switch mode {
        case .stretch:
            scaleX = targetW / curW
            scaleY = targetH / curH
        case .fit:
            let scale = min(targetW / curW, targetH / curH)
            scaleX = scale
            scaleY = scale
        case .fill:
            let scale = max(targetW / curW, targetH / curH)
            scaleX = scale
            scaleY = scale
        }

        if let filter = CIFilter(name: "CILanczosScaleTransform") {
            filter.setValue(currentImage, forKey: kCIInputImageKey)
            filter.setValue(scaleY, forKey: "inputScale")
            filter.setValue(scaleX / scaleY, forKey: "inputAspectRatio")
            if let output = filter.outputImage {
                if mode == .fill {
                    let scaledW = curW * scaleX
                    let scaledH = curH * scaleY
                    let offsetX = (scaledW - targetW) / 2
                    let offsetY = (scaledH - targetH) / 2
                    currentImage = output.cropped(to: CGRect(x: offsetX, y: offsetY, width: targetW, height: targetH))
                        .transformed(by: .init(translationX: -offsetX, y: -offsetY))
                } else {
                    currentImage = output
                }
            }
        }
    }

    public func rotate(degrees: Double) {
        pushHistory()
        let radians = degrees * .pi / 180.0
        currentImage = currentImage.transformed(by: .init(rotationAngle: CGFloat(radians)))
        // Shift to positive coordinates
        let extent = currentImage.extent
        if extent.origin.x < 0 || extent.origin.y < 0 {
            currentImage = currentImage.transformed(by: .init(
                translationX: -extent.origin.x, y: -extent.origin.y))
        }
    }

    public func flip(horizontal: Bool) {
        pushHistory()
        if horizontal {
            currentImage = currentImage.transformed(by: CGAffineTransform(scaleX: -1, y: 1)
                .translatedBy(x: -currentImage.extent.width, y: 0))
        } else {
            currentImage = currentImage.transformed(by: CGAffineTransform(scaleX: 1, y: -1)
                .translatedBy(x: 0, y: -currentImage.extent.height))
        }
    }

    // MARK: - Composite

    public func composite(overlay: CIImage, at position: CGPoint, opacity: Double = 1.0, blendMode: BlendMode = .normal) {
        pushHistory()
        var top = overlay.transformed(by: .init(translationX: position.x, y: position.y))

        if opacity < 1.0 {
            if let f = CIFilter(name: "CIColorMatrix") {
                f.setValue(top, forKey: kCIInputImageKey)
                f.setValue(CIVector(x: 0, y: 0, z: 0, w: CGFloat(opacity)), forKey: "inputAVector")
                if let o = f.outputImage { top = o }
            }
        }

        let filterName: String
        switch blendMode {
        case .normal:       filterName = "CISourceOverCompositing"
        case .multiply:     filterName = "CIMultiplyBlendMode"
        case .screen:       filterName = "CIScreenBlendMode"
        case .overlay:      filterName = "CIOverlayBlendMode"
        case .darken:       filterName = "CIDarkenBlendMode"
        case .lighten:      filterName = "CILightenBlendMode"
        case .colorDodge:   filterName = "CIColorDodgeBlendMode"
        case .colorBurn:    filterName = "CIColorBurnBlendMode"
        case .softLight:    filterName = "CISoftLightBlendMode"
        case .hardLight:    filterName = "CIHardLightBlendMode"
        case .difference:   filterName = "CIDifferenceBlendMode"
        case .exclusion:    filterName = "CIExclusionBlendMode"
        case .hue:          filterName = "CIHueBlendMode"
        case .saturation:   filterName = "CISaturationBlendMode"
        case .color:        filterName = "CIColorBlendMode"
        case .luminosity:   filterName = "CILuminosityBlendMode"
        }

        if let f = CIFilter(name: filterName) {
            f.setValue(currentImage, forKey: kCIInputBackgroundImageKey)
            f.setValue(top, forKey: kCIInputImageKey)
            if let o = f.outputImage {
                currentImage = o.cropped(to: CGRect(x: 0, y: 0,
                    width: CGFloat(width), height: CGFloat(height)))
            }
        }
    }

    // MARK: - Stylize Filters

    public func vignette(intensity: Double = 1.0, radius: Double = 1.0) throws {
        try applyFilter("CIVignette", parameters: [
            "inputIntensity": intensity, "inputRadius": radius
        ])
    }

    public func noiseReduction(level: Double = 0.02, sharpness: Double = 0.4) throws {
        try applyFilter("CINoiseReduction", parameters: [
            "inputNoiseLevel": level, "inputSharpness": sharpness
        ])
    }

    public func pixellate(scale: Double = 8.0) throws {
        try applyFilter("CIPixellate", parameters: ["inputScale": scale])
    }

    public func sepiaTone(intensity: Double = 1.0) throws {
        try applyFilter("CISepiaTone", parameters: ["inputIntensity": intensity])
    }

    public func colorMonochrome(color: CIColor, intensity: Double = 1.0) throws {
        try applyFilter("CIColorMonochrome", parameters: [
            "inputColor": color, "inputIntensity": intensity
        ])
    }

    public func bloom(radius: Double = 10, intensity: Double = 0.5) throws {
        try applyFilter("CIBloom", parameters: [
            "inputRadius": radius, "inputIntensity": intensity
        ])
    }

    public func edges(intensity: Double = 1.0) throws {
        try applyFilter("CIEdges", parameters: ["inputIntensity": intensity])
    }

    public func comicEffect() throws {
        try applyFilter("CIComicEffect")
    }

    public func crystallize(radius: Double = 20) throws {
        try applyFilter("CICrystallize", parameters: ["inputRadius": radius])
    }

    public func pointillize(radius: Double = 20) throws {
        try applyFilter("CIPointillize", parameters: ["inputRadius": radius])
    }

    // MARK: - Distortion

    public func bumpDistortion(center: CGPoint? = nil, radius: Double = 300, scale: Double = 0.5) throws {
        let c = center ?? CGPoint(x: CGFloat(width) / 2, y: CGFloat(height) / 2)
        try applyFilter("CIBumpDistortion", parameters: [
            "inputCenter": CIVector(cgPoint: c), "inputRadius": radius, "inputScale": scale
        ])
    }

    public func twirlDistortion(center: CGPoint? = nil, radius: Double = 300, angle: Double = 3.14) throws {
        let c = center ?? CGPoint(x: CGFloat(width) / 2, y: CGFloat(height) / 2)
        try applyFilter("CITwirlDistortion", parameters: [
            "inputCenter": CIVector(cgPoint: c), "inputRadius": radius, "inputAngle": angle
        ])
    }

    // MARK: - Render to CGImage

    public func renderCGImage() -> CGImage? {
        let extent = currentImage.extent
        return ciContext.createCGImage(currentImage, from: extent)
    }
}
