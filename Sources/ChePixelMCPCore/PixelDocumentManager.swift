import Foundation
import CoreImage

public class PixelDocumentManager {
    private var documents: [String: PixelDocument] = [:]
    private var originalPaths: [String: String] = [:]

    public init() {}

    // MARK: - Document Lifecycle

    public func createDocument(id: String, width: Int, height: Int, color: CIColor = .clear) throws -> PixelDocument {
        let doc = PixelDocument(width: width, height: height, color: color)
        documents[id] = doc
        return doc
    }

    public func openDocument(id: String, path: String) throws -> PixelDocument {
        let doc = try PixelDocument(fromFile: path)
        documents[id] = doc
        originalPaths[id] = path
        return doc
    }

    public func getDocument(_ id: String) throws -> PixelDocument {
        guard let doc = documents[id] else {
            throw PixelError.documentNotFound(id)
        }
        return doc
    }

    public func closeDocument(_ id: String) {
        documents.removeValue(forKey: id)
        originalPaths.removeValue(forKey: id)
    }

    public func listDocuments() -> [(id: String, width: Int, height: Int, path: String?)] {
        documents.map { (id: $0.key, width: $0.value.width, height: $0.value.height, path: originalPaths[$0.key]) }
            .sorted { $0.id < $1.id }
    }

    public func originalPath(for id: String) -> String? {
        originalPaths[id]
    }

    public var count: Int { documents.count }
}
