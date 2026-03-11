# che-pixel-mcp

像素圖形操作 MCP Server. Swift 原生，Core Image 驅動，本地運算，不依賴外部 API。

## Features

- Open, edit, and save raster images (PNG, JPEG, TIFF, HEIC)
- 200+ Core Image filters (blur, sharpen, color adjust, stylize, distort)
- Layer/region-based editing (crop, composite, mask)
- Color manipulation (levels, curves, hue/saturation, white balance)
- Session-based editing (open, edit, save lifecycle)
- Export to multiple formats and sizes
- Batch operations (apply filters across multiple images)

## Installation

### Claude Code CLI

```bash
mkdir -p ~/bin
# Download binary from releases
chmod +x ~/bin/ChePixelMCP
claude mcp add --scope user --transport stdio che-pixel-mcp -- ~/bin/ChePixelMCP
```

## Tools

| Tool | Description |
|------|-------------|
| `hello_world` | A simple hello world tool |

*More tools coming in v0.2.0.*

## License

MIT
