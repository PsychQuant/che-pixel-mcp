import Foundation
import ChePixelMCPCore

do {
    let server = try await ChePixelMCPServer()
    await server.run()
} catch {
    fputs("Error: \(error)\n", stderr)
    exit(1)
}
