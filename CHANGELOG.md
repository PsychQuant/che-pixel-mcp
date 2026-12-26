# Changelog

## [Unreleased]

## [0.2.0] - 2026-12-26

### Added

- MCP 2026-07-28, next to the older versions.

### Changed

- **macOS 15 is required**, because swift-sdk 1.0 needs it. 0.1.0 is the last version for macOS 13 and 14.
- An idle server no longer wakes up. It used to look for input every 10 ms, once for each open client session.
- swift-sdk 1.x through [che-mcp-kit-swift](https://github.com/PsychQuant/che-mcp-kit-swift), and Swift 6 language mode. Building needs Swift 6.2.3.
- Tools run one at a time, so two requests can no longer change a document at the same time.

## [0.1.0] - 2026-03-11

### Added
- Initial project structure
- **Document management**: create, open, save, close, list, info (7 tools)
- **Color adjustments**: brightness, contrast, saturation, hue, exposure, gamma, vibrance, highlights, shadows, temperature, tint + auto-enhance (2 tools)
- **Filters**: apply any Core Image filter, filter chains, gaussian blur, sharpen, unsharp mask (5 tools)
- **Stylize**: vignette, sepia, monochrome, noise reduction, pixellate, bloom, edges, comic, crystallize, pointillize (10 tools)
- **Region operations**: crop, resize (fit/fill/stretch), rotate, flip (4 tools)
- **Composite**: overlay with 16 blend modes (1 tool)
- **Distortion**: bump, twirl (2 tools)
- **Batch & utilities**: batch process, undo, preview, list filters, filter info (5 tools)
- 44 unit tests, all passing
