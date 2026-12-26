import XCTest
import CoreImage
import CheMCPKit
@testable import ChePixelMCPCore

final class ChePixelMCPTests: XCTestCase {

    // MARK: - PixelDocument Creation

    func testCreateBlankDocument() {
        let doc = PixelDocument(width: 800, height: 600, color: .white)
        XCTAssertEqual(doc.width, 800)
        XCTAssertEqual(doc.height, 600)
    }

    func testCreateTransparentDocument() {
        let doc = PixelDocument(width: 100, height: 100)
        XCTAssertEqual(doc.width, 100)
        XCTAssertEqual(doc.height, 100)
    }

    // MARK: - Color Adjustments

    func testAdjustBrightness() throws {
        let doc = PixelDocument(width: 200, height: 200, color: CIColor(red: 0.5, green: 0.5, blue: 0.5))
        var adj = ColorAdjustment()
        adj.brightness = 0.2
        try doc.adjustColors(adj)
        XCTAssertNotNil(doc.renderCGImage())
    }

    func testAdjustMultipleColors() throws {
        let doc = PixelDocument(width: 200, height: 200, color: .white)
        var adj = ColorAdjustment()
        adj.brightness = 0.1
        adj.contrast = 1.2
        adj.saturation = 0.8
        try doc.adjustColors(adj)
        XCTAssertEqual(doc.width, 200)
    }

    func testAdjustExposure() throws {
        let doc = PixelDocument(width: 200, height: 200, color: .white)
        var adj = ColorAdjustment()
        adj.exposure = 1.0
        try doc.adjustColors(adj)
        XCTAssertNotNil(doc.renderCGImage())
    }

    func testAdjustGamma() throws {
        let doc = PixelDocument(width: 200, height: 200, color: .white)
        var adj = ColorAdjustment()
        adj.gamma = 1.5
        try doc.adjustColors(adj)
        XCTAssertNotNil(doc.renderCGImage())
    }

    // MARK: - Filters

    func testGaussianBlur() throws {
        let doc = PixelDocument(width: 200, height: 200, color: .white)
        try doc.gaussianBlur(radius: 5)
        XCTAssertNotNil(doc.renderCGImage())
    }

    func testSharpen() throws {
        let doc = PixelDocument(width: 200, height: 200, color: .white)
        try doc.sharpen(sharpness: 0.5, radius: 2.0)
        XCTAssertNotNil(doc.renderCGImage())
    }

    func testUnsharpMask() throws {
        let doc = PixelDocument(width: 200, height: 200, color: .white)
        try doc.unsharpMask(radius: 3.0, intensity: 0.7)
        XCTAssertNotNil(doc.renderCGImage())
    }

    func testFilterChain() throws {
        let doc = PixelDocument(width: 200, height: 200, color: .white)
        try doc.applyFilterChain([
            FilterDescriptor(name: "CISepiaTone", parameters: ["inputIntensity": 0.8]),
            FilterDescriptor(name: "CIVignette", parameters: ["inputIntensity": 1.0, "inputRadius": 1.0])
        ])
        XCTAssertNotNil(doc.renderCGImage())
    }

    func testInvalidFilter() {
        let doc = PixelDocument(width: 200, height: 200, color: .white)
        XCTAssertThrowsError(try doc.applyFilter("CINonExistentFilter"))
    }

    // MARK: - Stylize

    func testSepiaTone() throws {
        let doc = PixelDocument(width: 200, height: 200, color: .white)
        try doc.sepiaTone(intensity: 0.8)
        XCTAssertNotNil(doc.renderCGImage())
    }

    func testVignette() throws {
        let doc = PixelDocument(width: 200, height: 200, color: .white)
        try doc.vignette(intensity: 1.5, radius: 2.0)
        XCTAssertNotNil(doc.renderCGImage())
    }

    func testMonochrome() throws {
        let doc = PixelDocument(width: 200, height: 200, color: .white)
        try doc.colorMonochrome(color: CIColor(red: 0.5, green: 0.3, blue: 0.1), intensity: 1.0)
        XCTAssertNotNil(doc.renderCGImage())
    }

    func testPixellate() throws {
        let doc = PixelDocument(width: 200, height: 200, color: .white)
        try doc.pixellate(scale: 10)
        XCTAssertNotNil(doc.renderCGImage())
    }

    func testBloom() throws {
        let doc = PixelDocument(width: 200, height: 200, color: .white)
        try doc.bloom(radius: 15, intensity: 0.8)
        XCTAssertNotNil(doc.renderCGImage())
    }

    func testEdges() throws {
        let doc = PixelDocument(width: 200, height: 200, color: .white)
        try doc.edges(intensity: 1.0)
        XCTAssertNotNil(doc.renderCGImage())
    }

    func testComicEffect() throws {
        let doc = PixelDocument(width: 200, height: 200, color: CIColor(red: 0.5, green: 0.3, blue: 0.8))
        try doc.comicEffect()
        XCTAssertNotNil(doc.renderCGImage())
    }

    func testCrystallize() throws {
        let doc = PixelDocument(width: 200, height: 200, color: .white)
        try doc.crystallize(radius: 15)
        XCTAssertNotNil(doc.renderCGImage())
    }

    func testPointillize() throws {
        let doc = PixelDocument(width: 200, height: 200, color: .white)
        try doc.pointillize(radius: 10)
        XCTAssertNotNil(doc.renderCGImage())
    }

    // MARK: - Region Operations

    func testCrop() {
        let doc = PixelDocument(width: 400, height: 300, color: .white)
        doc.crop(CropRegion(x: 50, y: 50, width: 200, height: 150))
        XCTAssertEqual(doc.width, 200)
        XCTAssertEqual(doc.height, 150)
    }

    func testResize() {
        let doc = PixelDocument(width: 800, height: 600, color: .white)
        doc.resize(width: 400, height: 300, mode: .stretch)
        XCTAssertEqual(doc.width, 400)
        XCTAssertEqual(doc.height, 300)
    }

    func testResizeFit() {
        let doc = PixelDocument(width: 800, height: 400, color: .white)
        doc.resize(width: 400, height: 400, mode: .fit)
        // Fit preserves aspect ratio; width constrains
        XCTAssertEqual(doc.width, 400)
        XCTAssertEqual(doc.height, 200)
    }

    func testRotate90() {
        let doc = PixelDocument(width: 200, height: 100, color: .white)
        doc.rotate(degrees: 90)
        // After 90° rotation, dimensions swap
        XCTAssertEqual(doc.width, 100)
        XCTAssertEqual(doc.height, 200)
    }

    func testFlipHorizontal() {
        let doc = PixelDocument(width: 200, height: 100, color: .white)
        doc.flip(horizontal: true)
        XCTAssertEqual(doc.width, 200)
        XCTAssertEqual(doc.height, 100)
    }

    func testFlipVertical() {
        let doc = PixelDocument(width: 200, height: 100, color: .white)
        doc.flip(horizontal: false)
        XCTAssertEqual(doc.width, 200)
        XCTAssertEqual(doc.height, 100)
    }

    // MARK: - Composite

    func testComposite() {
        let doc = PixelDocument(width: 400, height: 300, color: .white)
        let overlay = CIImage(color: CIColor(red: 1, green: 0, blue: 0, alpha: 0.5))
            .cropped(to: CGRect(x: 0, y: 0, width: 100, height: 100))
        doc.composite(overlay: overlay, at: CGPoint(x: 50, y: 50), opacity: 0.8, blendMode: .normal)
        XCTAssertEqual(doc.width, 400)
        XCTAssertEqual(doc.height, 300)
    }

    func testCompositeMultiplyBlend() {
        let doc = PixelDocument(width: 200, height: 200, color: .white)
        let overlay = CIImage(color: CIColor(red: 0.5, green: 0.5, blue: 0.5))
            .cropped(to: CGRect(x: 0, y: 0, width: 200, height: 200))
        doc.composite(overlay: overlay, at: .zero, blendMode: .multiply)
        XCTAssertNotNil(doc.renderCGImage())
    }

    // MARK: - Distortion

    func testBumpDistortion() throws {
        let doc = PixelDocument(width: 200, height: 200, color: .white)
        try doc.bumpDistortion(radius: 100, scale: 0.5)
        XCTAssertNotNil(doc.renderCGImage())
    }

    func testTwirlDistortion() throws {
        let doc = PixelDocument(width: 200, height: 200, color: .white)
        try doc.twirlDistortion(radius: 100, angle: 2.0)
        XCTAssertNotNil(doc.renderCGImage())
    }

    // MARK: - Undo

    func testUndo() throws {
        let doc = PixelDocument(width: 200, height: 200, color: .white)
        try doc.gaussianBlur(radius: 5)
        XCTAssertTrue(doc.canUndo)
        XCTAssertTrue(doc.undo())
    }

    func testUndoEmpty() {
        let doc = PixelDocument(width: 200, height: 200, color: .white)
        XCTAssertFalse(doc.canUndo)
        XCTAssertFalse(doc.undo())
    }

    // MARK: - Document Manager

    func testDocumentManagerLifecycle() throws {
        let mgr = PixelDocumentManager()
        let doc = try mgr.createDocument(id: "test", width: 100, height: 100)
        XCTAssertEqual(doc.width, 100)
        XCTAssertEqual(mgr.count, 1)

        let retrieved = try mgr.getDocument("test")
        XCTAssertEqual(retrieved.width, 100)

        mgr.closeDocument("test")
        XCTAssertEqual(mgr.count, 0)
        XCTAssertThrowsError(try mgr.getDocument("test"))
    }

    func testDocumentManagerListDocuments() throws {
        let mgr = PixelDocumentManager()
        _ = try mgr.createDocument(id: "a", width: 100, height: 100)
        _ = try mgr.createDocument(id: "b", width: 200, height: 200)
        let list = mgr.listDocuments()
        XCTAssertEqual(list.count, 2)
        XCTAssertEqual(list[0].id, "a")
        XCTAssertEqual(list[1].id, "b")
    }

    // MARK: - Export

    func testExportPNG() throws {
        let doc = PixelDocument(width: 100, height: 100, color: .white)
        let tmpPath = NSTemporaryDirectory() + "test_export.png"
        try PixelExporter.export(document: doc, to: tmpPath, format: .png)
        XCTAssertTrue(FileManager.default.fileExists(atPath: tmpPath))
        try? FileManager.default.removeItem(atPath: tmpPath)
    }

    func testExportJPEG() throws {
        let doc = PixelDocument(width: 100, height: 100, color: .white)
        let tmpPath = NSTemporaryDirectory() + "test_export.jpg"
        try PixelExporter.export(document: doc, to: tmpPath, format: .jpeg, quality: 0.85)
        XCTAssertTrue(FileManager.default.fileExists(atPath: tmpPath))
        try? FileManager.default.removeItem(atPath: tmpPath)
    }

    func testExportData() throws {
        let doc = PixelDocument(width: 100, height: 100, color: .white)
        let data = try PixelExporter.exportData(document: doc, format: .png)
        XCTAssertGreaterThan(data.count, 0)
    }

    func testPreview() throws {
        let doc = PixelDocument(width: 1000, height: 1000, color: .white)
        let png = try PixelExporter.preview(document: doc, maxDimension: 256)
        XCTAssertFalse(png.isEmpty)
    }

    // MARK: - Save/Reopen Round-Trip

    func testSaveAndReopen() throws {
        let doc = PixelDocument(width: 300, height: 200, color: CIColor(red: 1, green: 0, blue: 0))
        try doc.sepiaTone(intensity: 0.5)
        let tmpPath = NSTemporaryDirectory() + "roundtrip_test.png"
        try PixelExporter.export(document: doc, to: tmpPath, format: .png)

        let reopened = try PixelDocument(fromFile: tmpPath)
        XCTAssertEqual(reopened.width, 300)
        XCTAssertEqual(reopened.height, 200)
        try? FileManager.default.removeItem(atPath: tmpPath)
    }

    // MARK: - Filter Utilities

    func testListFilters() {
        let filters = PixelExporter.listCoreImageFilters()
        XCTAssertGreaterThan(filters.count, 100) // Core Image has 200+ filters
    }

    func testListFiltersByCategory() {
        let blurFilters = PixelExporter.listCoreImageFilters(category: "CICategoryBlur")
        XCTAssertGreaterThan(blurFilters.count, 0)
    }

    func testFilterInfo() {
        let info = PixelExporter.filterInfo("CIGaussianBlur")
        XCTAssertNotNil(info)
        XCTAssertEqual(info?["name"] as? String, "CIGaussianBlur")
    }

    func testFilterInfoNonExistent() {
        let info = PixelExporter.filterInfo("CIFakeFilter")
        XCTAssertNil(info)
    }

    // MARK: - Noise Reduction

    func testNoiseReduction() throws {
        let doc = PixelDocument(width: 200, height: 200, color: .white)
        try doc.noiseReduction(level: 0.05, sharpness: 0.3)
        XCTAssertNotNil(doc.renderCGImage())
    }
}

final class PixelToolCallTests: XCTestCase {
    private func call(_ server: ChePixelMCPServer, _ name: String, _ json: String) async throws -> CallTool.Result {
        let arguments = try JSONDecoder().decode([String: Value].self, from: Data(json.utf8))
        let result = await server.handleToolCall(.init(name: name, arguments: arguments))
        XCTAssertNotEqual(result.isError, true, "\(result.content)")
        return result
    }

    /// The numbers come as text, as models send them now and then.
    func testAPreviewIsAPNGImage() async throws {
        let server = try await ChePixelMCPServer()
        _ = try await call(server, "create_document", #"{"doc_id":"d","width":"40","height":20}"#)
        let result = try await call(server, "get_preview", #"{"doc_id":"d","max_dimension":"10"}"#)
        guard case .image(let png, let mimeType, _, _)? = result.content.last else { return XCTFail("\(result.content)") }
        XCTAssertEqual(mimeType, "image/png")
        XCTAssertEqual([UInt8](png.prefix(4)), [0x89, 0x50, 0x4E, 0x47])
    }
}
