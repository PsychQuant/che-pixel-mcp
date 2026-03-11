import Foundation
import ChePixelMCPCore

do {
    let server = try await ChePixelMCPServer()
    try await server.run()
} catch {
    fputs("Error: \(error)\n", stderr)
    exit(1)
}
