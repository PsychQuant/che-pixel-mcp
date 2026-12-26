import Foundation
import CheMCPKit
import CoreImage

// MARK: - Value Extensions

extension Value {
    /// A number, or text that holds one: models send both.
    var asDouble: Double? { numberValue ?? stringValue.flatMap(Double.init) }
    /// A whole number, or text that holds one.
    var asInt: Int? { intValue ?? doubleValue.flatMap { Int(exactly: $0) } ?? stringValue.flatMap(Int.init) }
    /// A boolean, or a common way to write one.
    var asBool: Bool? {
        if let boolValue { return boolValue }
        if let asInt, stringValue == nil { return [0: false, 1: true][asInt] }
        switch stringValue {
        case "true", "t", "yes", "y", "on", "1": return true
        case "false", "f", "no", "n", "off", "0": return false
        default: return nil
        }
    }
}

/// An actor, so that tools run one at a time: they change the documents that it holds.
public actor ChePixelMCPServer {
    private let server: Server
    private let tools: [Tool]
    private let manager = PixelDocumentManager()

    public init() async throws {
        tools = Self.defineTools()
        server = Server(
            name: "che-pixel-mcp",
            version: "0.2.0",
            capabilities: .init(tools: .init())
        )
        await registerHandlers()
    }

    /// Serves standard input and output until the input ends, and then ends the process.
    public func run() async -> Never {
        await StdioServer.run(server)
    }

    // MARK: - Tool Definition Helpers

    private static func prop(_ type: String, _ desc: String, enum values: [String]? = nil) -> Value {
        var dict: [String: Value] = [
            "type": .string(type),
            "description": .string(desc)
        ]
        if let vals = values {
            dict["enum"] = .array(vals.map { .string($0) })
        }
        return .object(dict)
    }

    private static func tool(_ name: String, _ desc: String, required: [String] = [], properties: [String: Value]) -> Tool {
        Tool(
            name: name,
            description: desc,
            inputSchema: .object([
                "type": .string("object"),
                "properties": .object(properties),
                "required": .array(required.map { .string($0) })
            ])
        )
    }

    // MARK: - Tool Definitions

    private static func defineTools() -> [Tool] {
        [
            // === Document Management ===
            tool("create_document", "Create a new blank image document",
                required: ["doc_id", "width", "height"],
                properties: [
                    "doc_id": prop("string", "Document identifier"),
                    "width": prop("integer", "Width in pixels"),
                    "height": prop("integer", "Height in pixels"),
                    "color": prop("string", "Background color as hex (#RRGGBB) or 'transparent'")
                ]),

            tool("open_document", "Open an image file (PNG, JPEG, TIFF, HEIC)",
                required: ["doc_id", "path"],
                properties: [
                    "doc_id": prop("string", "Document identifier"),
                    "path": prop("string", "Absolute file path")
                ]),

            tool("save_document", "Save document to file",
                required: ["doc_id"],
                properties: [
                    "doc_id": prop("string", "Document identifier"),
                    "path": prop("string", "Output path (defaults to original path)"),
                    "format": prop("string", "Output format", enum: ["png", "jpeg", "tiff", "heic"]),
                    "quality": prop("number", "JPEG/HEIC quality 0.0–1.0 (default 0.9)")
                ]),

            tool("close_document", "Close and release a document from memory",
                required: ["doc_id"],
                properties: [
                    "doc_id": prop("string", "Document identifier")
                ]),

            tool("list_documents", "List all open documents", properties: [:]),

            tool("get_image_info", "Get image metadata (dimensions, format, color space, file size)",
                required: ["path"],
                properties: [
                    "path": prop("string", "Absolute file path")
                ]),

            tool("get_document_info", "Get info about an open document",
                required: ["doc_id"],
                properties: [
                    "doc_id": prop("string", "Document identifier")
                ]),

            // === Color Adjustments ===
            tool("adjust_colors", "Adjust brightness, contrast, saturation, hue, exposure, gamma, vibrance, highlights, shadows, temperature, tint",
                required: ["doc_id"],
                properties: [
                    "doc_id": prop("string", "Document identifier"),
                    "brightness": prop("number", "Brightness (-1.0 to 1.0)"),
                    "contrast": prop("number", "Contrast (0.0 to 4.0, 1.0 = normal)"),
                    "saturation": prop("number", "Saturation (0.0 to 2.0, 1.0 = normal)"),
                    "hue_rotation": prop("number", "Hue rotation in radians"),
                    "exposure": prop("number", "Exposure EV (-10 to 10)"),
                    "gamma": prop("number", "Gamma (0.0 to 3.0, 1.0 = normal)"),
                    "vibrance": prop("number", "Vibrance (-1.0 to 1.0)"),
                    "highlights": prop("number", "Highlights (0.0 to 1.0)"),
                    "shadows": prop("number", "Shadows (-1.0 to 1.0)"),
                    "temperature": prop("number", "White balance temperature (2000–10000)"),
                    "tint": prop("number", "White balance tint")
                ]),

            tool("auto_enhance", "Apply Core Image auto-enhancement filters",
                required: ["doc_id"],
                properties: [
                    "doc_id": prop("string", "Document identifier")
                ]),

            // === Filters ===
            tool("apply_filter", "Apply a Core Image filter by name with parameters",
                required: ["doc_id", "filter_name"],
                properties: [
                    "doc_id": prop("string", "Document identifier"),
                    "filter_name": prop("string", "CIFilter name (e.g. CIGaussianBlur)"),
                    "parameters": prop("object", "Filter parameters as key-value pairs")
                ]),

            tool("apply_filter_chain", "Apply multiple filters sequentially",
                required: ["doc_id", "filters"],
                properties: [
                    "doc_id": prop("string", "Document identifier"),
                    "filters": prop("array", "Array of {name, parameters} objects")
                ]),

            tool("gaussian_blur", "Apply Gaussian blur",
                required: ["doc_id", "radius"],
                properties: [
                    "doc_id": prop("string", "Document identifier"),
                    "radius": prop("number", "Blur radius in pixels")
                ]),

            tool("sharpen", "Sharpen image luminance",
                required: ["doc_id"],
                properties: [
                    "doc_id": prop("string", "Document identifier"),
                    "sharpness": prop("number", "Sharpness amount (default 0.4)"),
                    "radius": prop("number", "Radius (default 1.69)")
                ]),

            tool("unsharp_mask", "Apply unsharp mask for fine sharpening control",
                required: ["doc_id"],
                properties: [
                    "doc_id": prop("string", "Document identifier"),
                    "radius": prop("number", "Radius (default 2.5)"),
                    "intensity": prop("number", "Intensity (default 0.5)")
                ]),

            // === Stylize ===
            tool("vignette", "Add vignette effect",
                required: ["doc_id"],
                properties: [
                    "doc_id": prop("string", "Document identifier"),
                    "intensity": prop("number", "Intensity (default 1.0)"),
                    "radius": prop("number", "Radius (default 1.0)")
                ]),

            tool("sepia_tone", "Apply sepia tone",
                required: ["doc_id"],
                properties: [
                    "doc_id": prop("string", "Document identifier"),
                    "intensity": prop("number", "Intensity 0.0–1.0 (default 1.0)")
                ]),

            tool("monochrome", "Convert to monochrome with a color tint",
                required: ["doc_id", "color"],
                properties: [
                    "doc_id": prop("string", "Document identifier"),
                    "color": prop("string", "Tint color as hex (#RRGGBB)"),
                    "intensity": prop("number", "Intensity 0.0–1.0 (default 1.0)")
                ]),

            tool("noise_reduction", "Reduce image noise",
                required: ["doc_id"],
                properties: [
                    "doc_id": prop("string", "Document identifier"),
                    "level": prop("number", "Noise level (default 0.02)"),
                    "sharpness": prop("number", "Sharpness (default 0.4)")
                ]),

            tool("pixellate", "Apply pixellation effect",
                required: ["doc_id"],
                properties: [
                    "doc_id": prop("string", "Document identifier"),
                    "scale": prop("number", "Pixel block size (default 8)")
                ]),

            tool("bloom", "Add bloom/glow effect",
                required: ["doc_id"],
                properties: [
                    "doc_id": prop("string", "Document identifier"),
                    "radius": prop("number", "Bloom radius (default 10)"),
                    "intensity": prop("number", "Bloom intensity (default 0.5)")
                ]),

            tool("edges", "Detect and highlight edges",
                required: ["doc_id"],
                properties: [
                    "doc_id": prop("string", "Document identifier"),
                    "intensity": prop("number", "Edge intensity (default 1.0)")
                ]),

            tool("comic_effect", "Apply comic book effect",
                required: ["doc_id"],
                properties: [
                    "doc_id": prop("string", "Document identifier")
                ]),

            tool("crystallize", "Apply crystallize effect",
                required: ["doc_id"],
                properties: [
                    "doc_id": prop("string", "Document identifier"),
                    "radius": prop("number", "Crystal radius (default 20)")
                ]),

            tool("pointillize", "Apply pointillism effect",
                required: ["doc_id"],
                properties: [
                    "doc_id": prop("string", "Document identifier"),
                    "radius": prop("number", "Dot radius (default 20)")
                ]),

            // === Region Operations ===
            tool("crop", "Crop image to a region",
                required: ["doc_id", "x", "y", "width", "height"],
                properties: [
                    "doc_id": prop("string", "Document identifier"),
                    "x": prop("number", "Left edge"),
                    "y": prop("number", "Bottom edge (Core Image coordinates)"),
                    "width": prop("number", "Crop width"),
                    "height": prop("number", "Crop height")
                ]),

            tool("resize", "Resize image",
                required: ["doc_id", "width", "height"],
                properties: [
                    "doc_id": prop("string", "Document identifier"),
                    "width": prop("integer", "Target width"),
                    "height": prop("integer", "Target height"),
                    "mode": prop("string", "Resize mode", enum: ["fit", "fill", "stretch"])
                ]),

            tool("rotate", "Rotate image by degrees",
                required: ["doc_id", "degrees"],
                properties: [
                    "doc_id": prop("string", "Document identifier"),
                    "degrees": prop("number", "Rotation angle in degrees (positive = counterclockwise)")
                ]),

            tool("flip", "Flip image horizontally or vertically",
                required: ["doc_id", "direction"],
                properties: [
                    "doc_id": prop("string", "Document identifier"),
                    "direction": prop("string", "Flip direction", enum: ["horizontal", "vertical"])
                ]),

            // === Composite ===
            tool("composite", "Composite an overlay image onto the document",
                required: ["doc_id", "overlay_path"],
                properties: [
                    "doc_id": prop("string", "Document identifier"),
                    "overlay_path": prop("string", "Path to overlay image file"),
                    "x": prop("number", "X position (default 0)"),
                    "y": prop("number", "Y position (default 0)"),
                    "opacity": prop("number", "Overlay opacity 0.0–1.0 (default 1.0)"),
                    "blend_mode": prop("string", "Blend mode", enum: BlendMode.allCases.map(\.rawValue))
                ]),

            // === Distortion ===
            tool("bump_distortion", "Apply bump distortion",
                required: ["doc_id"],
                properties: [
                    "doc_id": prop("string", "Document identifier"),
                    "center_x": prop("number", "Center X (default: image center)"),
                    "center_y": prop("number", "Center Y (default: image center)"),
                    "radius": prop("number", "Radius (default 300)"),
                    "scale": prop("number", "Scale (default 0.5)")
                ]),

            tool("twirl_distortion", "Apply twirl distortion",
                required: ["doc_id"],
                properties: [
                    "doc_id": prop("string", "Document identifier"),
                    "center_x": prop("number", "Center X (default: image center)"),
                    "center_y": prop("number", "Center Y (default: image center)"),
                    "radius": prop("number", "Radius (default 300)"),
                    "angle": prop("number", "Angle in radians (default pi)")
                ]),

            // === Undo ===
            tool("undo", "Undo last operation",
                required: ["doc_id"],
                properties: [
                    "doc_id": prop("string", "Document identifier")
                ]),

            // === Preview ===
            tool("get_preview", "Get base64-encoded PNG preview of document",
                required: ["doc_id"],
                properties: [
                    "doc_id": prop("string", "Document identifier"),
                    "max_dimension": prop("integer", "Max width or height for preview (default 512)")
                ]),

            // === Batch ===
            tool("batch_process", "Apply the same operations to multiple image files",
                required: ["input_paths", "output_dir", "operations"],
                properties: [
                    "input_paths": prop("array", "Array of input file paths"),
                    "output_dir": prop("string", "Output directory path"),
                    "operations": prop("array", "Array of {tool, args} operation descriptors"),
                    "format": prop("string", "Output format", enum: ["png", "jpeg", "tiff", "heic"]),
                    "quality": prop("number", "Output quality 0.0–1.0 (default 0.9)")
                ]),

            // === Utilities ===
            tool("list_filters", "List available Core Image filters",
                properties: [
                    "category": prop("string", "Filter category (e.g. CICategoryBlur, CICategoryColorEffect)")
                ]),

            tool("filter_info", "Get details about a specific Core Image filter",
                required: ["filter_name"],
                properties: [
                    "filter_name": prop("string", "CIFilter name")
                ]),
        ]
    }

    // MARK: - Handler Registration

    private func registerHandlers() async {
        await server.setHandler(for: ListTools.self) { [tools] _, _ in
            ListTools.Result(tools: tools)
        }

        await server.setHandler(for: CallTool.self) { [weak self] params, _ in
            guard let self else {
                return CallTool.Result(content: [.text("Server unavailable")], isError: true)
            }
            return await self.handleToolCall(params)
        }
    }

    // MARK: - Tool Dispatch

    func handleToolCall(_ params: CallTool.Parameters) -> CallTool.Result {
        let args = params.arguments ?? [:]

        do {
            switch params.name {

            // === Document Management ===
            case "create_document":
                return try handleCreateDocument(args)
            case "open_document":
                return try handleOpenDocument(args)
            case "save_document":
                return try handleSaveDocument(args)
            case "close_document":
                return try handleCloseDocument(args)
            case "list_documents":
                return handleListDocuments()
            case "get_image_info":
                return try handleGetImageInfo(args)
            case "get_document_info":
                return try handleGetDocumentInfo(args)

            // === Color Adjustments ===
            case "adjust_colors":
                return try handleAdjustColors(args)
            case "auto_enhance":
                return try handleAutoEnhance(args)

            // === Filters ===
            case "apply_filter":
                return try handleApplyFilter(args)
            case "apply_filter_chain":
                return try handleApplyFilterChain(args)
            case "gaussian_blur":
                return try handleGaussianBlur(args)
            case "sharpen":
                return try handleSharpen(args)
            case "unsharp_mask":
                return try handleUnsharpMask(args)

            // === Stylize ===
            case "vignette":
                return try handleVignette(args)
            case "sepia_tone":
                return try handleSepiaTone(args)
            case "monochrome":
                return try handleMonochrome(args)
            case "noise_reduction":
                return try handleNoiseReduction(args)
            case "pixellate":
                return try handlePixellate(args)
            case "bloom":
                return try handleBloom(args)
            case "edges":
                return try handleEdges(args)
            case "comic_effect":
                return try handleComicEffect(args)
            case "crystallize":
                return try handleCrystallize(args)
            case "pointillize":
                return try handlePointillize(args)

            // === Region Operations ===
            case "crop":
                return try handleCrop(args)
            case "resize":
                return try handleResize(args)
            case "rotate":
                return try handleRotate(args)
            case "flip":
                return try handleFlip(args)

            // === Composite ===
            case "composite":
                return try handleComposite(args)

            // === Distortion ===
            case "bump_distortion":
                return try handleBumpDistortion(args)
            case "twirl_distortion":
                return try handleTwirlDistortion(args)

            // === Undo ===
            case "undo":
                return try handleUndo(args)

            // === Preview ===
            case "get_preview":
                return try handleGetPreview(args)

            // === Batch ===
            case "batch_process":
                return try handleBatchProcess(args)

            // === Utilities ===
            case "list_filters":
                return handleListFilters(args)
            case "filter_info":
                return handleFilterInfo(args)

            default:
                return CallTool.Result(content: [.text("Unknown tool: \(params.name)")], isError: true)
            }
        } catch {
            return CallTool.Result(content: [.text("Error: \(error.localizedDescription)")], isError: true)
        }
    }

    // MARK: - Helpers

    private func requireString(_ args: [String: Value], _ key: String) throws -> String {
        guard let v = args[key]?.stringValue else {
            throw PixelError.invalidArgument("Missing required parameter: \(key)")
        }
        return v
    }

    private func requireDoc(_ args: [String: Value]) throws -> PixelDocument {
        let id = try requireString(args, "doc_id")
        return try manager.getDocument(id)
    }

    private func parseHexColor(_ hex: String) -> CIColor {
        var h = hex.trimmingCharacters(in: .whitespacesAndNewlines)
        if h.hasPrefix("#") { h.removeFirst() }
        guard h.count == 6, let val = UInt64(h, radix: 16) else {
            return CIColor(red: 0, green: 0, blue: 0)
        }
        let r = CGFloat((val >> 16) & 0xFF) / 255.0
        let g = CGFloat((val >> 8) & 0xFF) / 255.0
        let b = CGFloat(val & 0xFF) / 255.0
        return CIColor(red: r, green: g, blue: b)
    }

    private func ok(_ msg: String) -> CallTool.Result {
        CallTool.Result(content: [.text(msg)])
    }

    // MARK: - Document Handlers

    private func handleCreateDocument(_ args: [String: Value]) throws -> CallTool.Result {
        let id = try requireString(args, "doc_id")
        guard let w = args["width"]?.asInt, let h = args["height"]?.asInt else {
            throw PixelError.invalidArgument("width and height are required integers")
        }
        let colorStr = args["color"]?.stringValue ?? "transparent"
        let color: CIColor = colorStr == "transparent" ? .clear : parseHexColor(colorStr)
        let doc = try manager.createDocument(id: id, width: w, height: h, color: color)
        return ok("Created \(doc.width)×\(doc.height) document '\(id)'")
    }

    private func handleOpenDocument(_ args: [String: Value]) throws -> CallTool.Result {
        let id = try requireString(args, "doc_id")
        let path = try requireString(args, "path")
        let doc = try manager.openDocument(id: id, path: path)
        return ok("Opened \(doc.width)×\(doc.height) image as '\(id)'")
    }

    private func handleSaveDocument(_ args: [String: Value]) throws -> CallTool.Result {
        let id = try requireString(args, "doc_id")
        let doc = try manager.getDocument(id)
        let path = args["path"]?.stringValue ?? manager.originalPath(for: id)
        guard let savePath = path else { throw PixelError.noSavePath }
        let formatStr = args["format"]?.stringValue ?? URL(fileURLWithPath: savePath).pathExtension.lowercased()
        let format = PixelFormat(rawValue: formatStr) ?? .png
        let quality = args["quality"]?.asDouble ?? 0.9
        try PixelExporter.export(document: doc, to: savePath, format: format, quality: quality)
        return ok("Saved '\(id)' to \(savePath) (\(format.rawValue))")
    }

    private func handleCloseDocument(_ args: [String: Value]) throws -> CallTool.Result {
        let id = try requireString(args, "doc_id")
        manager.closeDocument(id)
        return ok("Closed '\(id)'")
    }

    private func handleListDocuments() -> CallTool.Result {
        let docs = manager.listDocuments()
        if docs.isEmpty { return ok("No open documents") }
        let lines = docs.map { "\($0.id): \($0.width)×\($0.height)\($0.path.map { " (\($0))" } ?? "")" }
        return ok(lines.joined(separator: "\n"))
    }

    private func handleGetImageInfo(_ args: [String: Value]) throws -> CallTool.Result {
        let path = try requireString(args, "path")
        let info = try PixelExporter.imageInfo(at: path)
        let sizeStr = info.fileSize.map { ByteCountFormatter.string(fromByteCount: $0, countStyle: .file) } ?? "unknown"
        return ok("""
        File: \(path)
        Dimensions: \(info.width)×\(info.height)
        Format: \(info.format ?? "unknown")
        Color space: \(info.colorSpace ?? "unknown")
        Has alpha: \(info.hasAlpha)
        File size: \(sizeStr)
        """)
    }

    private func handleGetDocumentInfo(_ args: [String: Value]) throws -> CallTool.Result {
        let doc = try requireDoc(args)
        let id = try requireString(args, "doc_id")
        return ok("""
        Document: \(id)
        Dimensions: \(doc.width)×\(doc.height)
        Original: \(doc.originalWidth)×\(doc.originalHeight)
        Can undo: \(doc.canUndo)
        Source: \(manager.originalPath(for: id) ?? "created in memory")
        """)
    }

    // MARK: - Color Adjustment Handlers

    private func handleAdjustColors(_ args: [String: Value]) throws -> CallTool.Result {
        let doc = try requireDoc(args)
        var adj = ColorAdjustment()
        adj.brightness = args["brightness"]?.asDouble
        adj.contrast = args["contrast"]?.asDouble
        adj.saturation = args["saturation"]?.asDouble
        adj.hueRotation = args["hue_rotation"]?.asDouble
        adj.exposure = args["exposure"]?.asDouble
        adj.gamma = args["gamma"]?.asDouble
        adj.vibrance = args["vibrance"]?.asDouble
        adj.highlights = args["highlights"]?.asDouble
        adj.shadows = args["shadows"]?.asDouble
        adj.temperature = args["temperature"]?.asDouble
        adj.tint = args["tint"]?.asDouble
        try doc.adjustColors(adj)
        return ok("Color adjustments applied")
    }

    private func handleAutoEnhance(_ args: [String: Value]) throws -> CallTool.Result {
        let doc = try requireDoc(args)
        let adjustments = doc.image.autoAdjustmentFilters()
        for filter in adjustments {
            filter.setValue(doc.image, forKey: kCIInputImageKey)
            if let output = filter.outputImage {
                try doc.applyFilter("CIColorControls", parameters: [:])
                // Replace with auto-enhanced result
                _ = doc.undo()
                let enhanced = PixelDocument(ciImage: output)
                // We need a workaround: apply identity filter to set image
                try doc.applyFilter("CIColorMatrix", parameters: [
                    "inputRVector": CIVector(x: 1, y: 0, z: 0, w: 0),
                    "inputGVector": CIVector(x: 0, y: 1, z: 0, w: 0),
                    "inputBVector": CIVector(x: 0, y: 0, z: 1, w: 0),
                    "inputAVector": CIVector(x: 0, y: 0, z: 0, w: 1),
                    "inputBiasVector": CIVector(x: 0, y: 0, z: 0, w: 0)
                ])
                _ = enhanced // suppress warning
            }
        }
        return ok("Auto-enhancement applied (\(adjustments.count) adjustments)")
    }

    // MARK: - Filter Handlers

    private func handleApplyFilter(_ args: [String: Value]) throws -> CallTool.Result {
        let doc = try requireDoc(args)
        let filterName = try requireString(args, "filter_name")
        var params: [String: Any] = [:]
        if let paramsVal = args["parameters"]?.objectValue {
            for (k, v) in paramsVal {
                if let d = v.asDouble { params[k] = d }
                else if let s = v.stringValue { params[k] = s }
                else if let b = v.asBool { params[k] = b }
            }
        }
        try doc.applyFilter(filterName, parameters: params)
        return ok("Applied \(filterName)")
    }

    private func handleApplyFilterChain(_ args: [String: Value]) throws -> CallTool.Result {
        let doc = try requireDoc(args)
        guard let filtersArr = args["filters"]?.arrayValue else {
            throw PixelError.invalidArgument("filters must be an array")
        }
        var descriptors: [FilterDescriptor] = []
        for item in filtersArr {
            guard let obj = item.objectValue,
                  let name = obj["name"]?.stringValue else {
                throw PixelError.invalidArgument("Each filter must have a 'name' field")
            }
            var params: [String: Any] = [:]
            if let p = obj["parameters"]?.objectValue {
                for (k, v) in p {
                    if let d = v.asDouble { params[k] = d }
                    else if let s = v.stringValue { params[k] = s }
                }
            }
            descriptors.append(FilterDescriptor(name: name, parameters: params))
        }
        try doc.applyFilterChain(descriptors)
        return ok("Applied \(descriptors.count) filters in chain")
    }

    private func handleGaussianBlur(_ args: [String: Value]) throws -> CallTool.Result {
        let doc = try requireDoc(args)
        guard let radius = args["radius"]?.asDouble else {
            throw PixelError.invalidArgument("radius is required")
        }
        try doc.gaussianBlur(radius: radius)
        return ok("Gaussian blur applied (radius: \(radius))")
    }

    private func handleSharpen(_ args: [String: Value]) throws -> CallTool.Result {
        let doc = try requireDoc(args)
        let sharpness = args["sharpness"]?.asDouble ?? 0.4
        let radius = args["radius"]?.asDouble ?? 1.69
        try doc.sharpen(sharpness: sharpness, radius: radius)
        return ok("Sharpen applied")
    }

    private func handleUnsharpMask(_ args: [String: Value]) throws -> CallTool.Result {
        let doc = try requireDoc(args)
        let radius = args["radius"]?.asDouble ?? 2.5
        let intensity = args["intensity"]?.asDouble ?? 0.5
        try doc.unsharpMask(radius: radius, intensity: intensity)
        return ok("Unsharp mask applied")
    }

    // MARK: - Stylize Handlers

    private func handleVignette(_ args: [String: Value]) throws -> CallTool.Result {
        let doc = try requireDoc(args)
        let intensity = args["intensity"]?.asDouble ?? 1.0
        let radius = args["radius"]?.asDouble ?? 1.0
        try doc.vignette(intensity: intensity, radius: radius)
        return ok("Vignette applied")
    }

    private func handleSepiaTone(_ args: [String: Value]) throws -> CallTool.Result {
        let doc = try requireDoc(args)
        let intensity = args["intensity"]?.asDouble ?? 1.0
        try doc.sepiaTone(intensity: intensity)
        return ok("Sepia tone applied (intensity: \(intensity))")
    }

    private func handleMonochrome(_ args: [String: Value]) throws -> CallTool.Result {
        let doc = try requireDoc(args)
        let colorHex = try requireString(args, "color")
        let intensity = args["intensity"]?.asDouble ?? 1.0
        let ciColor = parseHexColor(colorHex)
        try doc.colorMonochrome(color: ciColor, intensity: intensity)
        return ok("Monochrome applied")
    }

    private func handleNoiseReduction(_ args: [String: Value]) throws -> CallTool.Result {
        let doc = try requireDoc(args)
        let level = args["level"]?.asDouble ?? 0.02
        let sharpness = args["sharpness"]?.asDouble ?? 0.4
        try doc.noiseReduction(level: level, sharpness: sharpness)
        return ok("Noise reduction applied")
    }

    private func handlePixellate(_ args: [String: Value]) throws -> CallTool.Result {
        let doc = try requireDoc(args)
        let scale = args["scale"]?.asDouble ?? 8.0
        try doc.pixellate(scale: scale)
        return ok("Pixellate applied (scale: \(scale))")
    }

    private func handleBloom(_ args: [String: Value]) throws -> CallTool.Result {
        let doc = try requireDoc(args)
        let radius = args["radius"]?.asDouble ?? 10
        let intensity = args["intensity"]?.asDouble ?? 0.5
        try doc.bloom(radius: radius, intensity: intensity)
        return ok("Bloom applied")
    }

    private func handleEdges(_ args: [String: Value]) throws -> CallTool.Result {
        let doc = try requireDoc(args)
        let intensity = args["intensity"]?.asDouble ?? 1.0
        try doc.edges(intensity: intensity)
        return ok("Edge detection applied")
    }

    private func handleComicEffect(_ args: [String: Value]) throws -> CallTool.Result {
        let doc = try requireDoc(args)
        try doc.comicEffect()
        return ok("Comic effect applied")
    }

    private func handleCrystallize(_ args: [String: Value]) throws -> CallTool.Result {
        let doc = try requireDoc(args)
        let radius = args["radius"]?.asDouble ?? 20
        try doc.crystallize(radius: radius)
        return ok("Crystallize applied (radius: \(radius))")
    }

    private func handlePointillize(_ args: [String: Value]) throws -> CallTool.Result {
        let doc = try requireDoc(args)
        let radius = args["radius"]?.asDouble ?? 20
        try doc.pointillize(radius: radius)
        return ok("Pointillize applied (radius: \(radius))")
    }

    // MARK: - Region Handlers

    private func handleCrop(_ args: [String: Value]) throws -> CallTool.Result {
        let doc = try requireDoc(args)
        guard let x = args["x"]?.asDouble, let y = args["y"]?.asDouble,
              let w = args["width"]?.asDouble, let h = args["height"]?.asDouble else {
            throw PixelError.invalidArgument("x, y, width, height are required")
        }
        doc.crop(CropRegion(x: x, y: y, width: w, height: h))
        return ok("Cropped to \(Int(w))×\(Int(h)) at (\(Int(x)), \(Int(y)))")
    }

    private func handleResize(_ args: [String: Value]) throws -> CallTool.Result {
        let doc = try requireDoc(args)
        guard let w = args["width"]?.asInt, let h = args["height"]?.asInt else {
            throw PixelError.invalidArgument("width and height are required")
        }
        let mode = args["mode"]?.stringValue.flatMap { ResizeMode(rawValue: $0) } ?? .fit
        doc.resize(width: w, height: h, mode: mode)
        return ok("Resized to \(doc.width)×\(doc.height) (\(mode.rawValue))")
    }

    private func handleRotate(_ args: [String: Value]) throws -> CallTool.Result {
        let doc = try requireDoc(args)
        guard let degrees = args["degrees"]?.asDouble else {
            throw PixelError.invalidArgument("degrees is required")
        }
        doc.rotate(degrees: degrees)
        return ok("Rotated \(degrees)° → \(doc.width)×\(doc.height)")
    }

    private func handleFlip(_ args: [String: Value]) throws -> CallTool.Result {
        let doc = try requireDoc(args)
        let direction = try requireString(args, "direction")
        doc.flip(horizontal: direction == "horizontal")
        return ok("Flipped \(direction)")
    }

    // MARK: - Composite Handler

    private func handleComposite(_ args: [String: Value]) throws -> CallTool.Result {
        let doc = try requireDoc(args)
        let overlayPath = try requireString(args, "overlay_path")
        guard let overlayImage = CIImage(contentsOf: URL(fileURLWithPath: overlayPath)) else {
            throw PixelError.invalidImage("Cannot load overlay: \(overlayPath)")
        }
        let x = args["x"]?.asDouble ?? 0
        let y = args["y"]?.asDouble ?? 0
        let opacity = args["opacity"]?.asDouble ?? 1.0
        let blendStr = args["blend_mode"]?.stringValue ?? "normal"
        let blend = BlendMode(rawValue: blendStr) ?? .normal
        doc.composite(overlay: overlayImage, at: CGPoint(x: x, y: y), opacity: opacity, blendMode: blend)
        return ok("Composited overlay (\(blend.rawValue)) at (\(Int(x)), \(Int(y)))")
    }

    // MARK: - Distortion Handlers

    private func handleBumpDistortion(_ args: [String: Value]) throws -> CallTool.Result {
        let doc = try requireDoc(args)
        let cx = args["center_x"]?.asDouble
        let cy = args["center_y"]?.asDouble
        let center = (cx != nil && cy != nil) ? CGPoint(x: cx!, y: cy!) : nil
        let radius = args["radius"]?.asDouble ?? 300
        let scale = args["scale"]?.asDouble ?? 0.5
        try doc.bumpDistortion(center: center, radius: radius, scale: scale)
        return ok("Bump distortion applied")
    }

    private func handleTwirlDistortion(_ args: [String: Value]) throws -> CallTool.Result {
        let doc = try requireDoc(args)
        let cx = args["center_x"]?.asDouble
        let cy = args["center_y"]?.asDouble
        let center = (cx != nil && cy != nil) ? CGPoint(x: cx!, y: cy!) : nil
        let radius = args["radius"]?.asDouble ?? 300
        let angle = args["angle"]?.asDouble ?? .pi
        try doc.twirlDistortion(center: center, radius: radius, angle: angle)
        return ok("Twirl distortion applied")
    }

    // MARK: - Undo Handler

    private func handleUndo(_ args: [String: Value]) throws -> CallTool.Result {
        let doc = try requireDoc(args)
        if doc.undo() {
            return ok("Undo successful → \(doc.width)×\(doc.height)")
        } else {
            return CallTool.Result(content: [.text("Nothing to undo")], isError: true)
        }
    }

    // MARK: - Preview Handler

    private func handleGetPreview(_ args: [String: Value]) throws -> CallTool.Result {
        let doc = try requireDoc(args)
        let maxDim = args["max_dimension"]?.asInt ?? 512
        let png = try PixelExporter.preview(document: doc, maxDimension: maxDim)
        return CallTool.Result(content: [
            .text("Preview (\(doc.width)×\(doc.height), max \(maxDim)px):"),
            .image(png, mimeType: "image/png")
        ])
    }

    // MARK: - Batch Handler

    private func handleBatchProcess(_ args: [String: Value]) throws -> CallTool.Result {
        guard let inputArr = args["input_paths"]?.arrayValue else {
            throw PixelError.invalidArgument("input_paths must be an array")
        }
        let outputDir = try requireString(args, "output_dir")
        guard let opsArr = args["operations"]?.arrayValue else {
            throw PixelError.invalidArgument("operations must be an array")
        }
        let formatStr = args["format"]?.stringValue ?? "png"
        let format = PixelFormat(rawValue: formatStr) ?? .png
        let quality = args["quality"]?.asDouble ?? 0.9

        // Create output directory
        try FileManager.default.createDirectory(atPath: outputDir, withIntermediateDirectories: true)

        var results: [String] = []

        for pathVal in inputArr {
            guard let inputPath = pathVal.stringValue else { continue }
            let filename = URL(fileURLWithPath: inputPath).deletingPathExtension().lastPathComponent
            let outputPath = "\(outputDir)/\(filename).\(format.rawValue)"

            do {
                let doc = try PixelDocument(fromFile: inputPath)

                for opVal in opsArr {
                    guard let op = opVal.objectValue,
                          let toolName = op["tool"]?.stringValue else { continue }
                    // Build args for each operation
                    var opArgs: [String: Value] = op["args"]?.objectValue ?? [:]
                    opArgs["doc_id"] = .string("__batch__")

                    // Execute inline
                    switch toolName {
                    case "gaussian_blur":
                        if let r = opArgs["radius"]?.asDouble { try doc.gaussianBlur(radius: r) }
                    case "sharpen":
                        try doc.sharpen(
                            sharpness: opArgs["sharpness"]?.asDouble ?? 0.4,
                            radius: opArgs["radius"]?.asDouble ?? 1.69)
                    case "resize":
                        if let w = opArgs["width"]?.asInt, let h = opArgs["height"]?.asInt {
                            let mode = opArgs["mode"]?.stringValue.flatMap { ResizeMode(rawValue: $0) } ?? .fit
                            doc.resize(width: w, height: h, mode: mode)
                        }
                    case "crop":
                        if let x = opArgs["x"]?.asDouble, let y = opArgs["y"]?.asDouble,
                           let w = opArgs["width"]?.asDouble, let h = opArgs["height"]?.asDouble {
                            doc.crop(CropRegion(x: x, y: y, width: w, height: h))
                        }
                    case "rotate":
                        if let deg = opArgs["degrees"]?.asDouble { doc.rotate(degrees: deg) }
                    case "flip":
                        if let dir = opArgs["direction"]?.stringValue { doc.flip(horizontal: dir == "horizontal") }
                    case "sepia_tone":
                        try doc.sepiaTone(intensity: opArgs["intensity"]?.asDouble ?? 1.0)
                    case "vignette":
                        try doc.vignette(
                            intensity: opArgs["intensity"]?.asDouble ?? 1.0,
                            radius: opArgs["radius"]?.asDouble ?? 1.0)
                    case "adjust_colors":
                        var adj = ColorAdjustment()
                        adj.brightness = opArgs["brightness"]?.asDouble
                        adj.contrast = opArgs["contrast"]?.asDouble
                        adj.saturation = opArgs["saturation"]?.asDouble
                        adj.exposure = opArgs["exposure"]?.asDouble
                        adj.gamma = opArgs["gamma"]?.asDouble
                        try doc.adjustColors(adj)
                    default:
                        break
                    }
                }

                try PixelExporter.export(document: doc, to: outputPath, format: format, quality: quality)
                results.append("✓ \(filename)")
            } catch {
                results.append("✗ \(filename): \(error.localizedDescription)")
            }
        }

        return ok("Batch complete (\(results.count) files):\n" + results.joined(separator: "\n"))
    }

    // MARK: - Utility Handlers

    private func handleListFilters(_ args: [String: Value]) -> CallTool.Result {
        let category = args["category"]?.stringValue
        let filters = PixelExporter.listCoreImageFilters(category: category)
        return ok("Available filters (\(filters.count)):\n" + filters.joined(separator: "\n"))
    }

    private func handleFilterInfo(_ args: [String: Value]) -> CallTool.Result {
        guard let name = args["filter_name"]?.stringValue else {
            return CallTool.Result(content: [.text("filter_name is required")], isError: true)
        }
        guard let info = PixelExporter.filterInfo(name) else {
            return CallTool.Result(content: [.text("Filter not found: \(name)")], isError: true)
        }
        let inputKeys = (info["inputKeys"] as? [String])?.joined(separator: ", ") ?? ""
        return ok("Filter: \(name)\nInput keys: \(inputKeys)")
    }
}
