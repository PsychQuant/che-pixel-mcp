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

### Document Management

| Tool | Description |
|------|-------------|
| `create_document` | Create a new blank image document |
| `open_document` | Open an image file (PNG, JPEG, TIFF, HEIC) |
| `save_document` | Save document to file |
| `close_document` | Close and release a document from memory |
| `list_documents` | List all open documents |
| `get_image_info` | Get image metadata (dimensions, format, color space, file size) |
| `get_document_info` | Get info about an open document |

### Color Adjustments

| Tool | Description |
|------|-------------|
| `adjust_colors` | Adjust brightness, contrast, saturation, hue, exposure, gamma, vibrance, highlights, shadows, temperature, tint |
| `auto_enhance` | Apply Core Image auto-enhancement filters |

### Filters

| Tool | Description |
|------|-------------|
| `apply_filter` | Apply a Core Image filter by name with parameters |
| `apply_filter_chain` | Apply multiple filters sequentially |
| `gaussian_blur` | Apply Gaussian blur |
| `sharpen` | Sharpen image luminance |
| `unsharp_mask` | Apply unsharp mask for fine sharpening control |

### Stylize

| Tool | Description |
|------|-------------|
| `vignette` | Add vignette effect |
| `sepia_tone` | Apply sepia tone |
| `monochrome` | Convert to monochrome with a color tint |
| `noise_reduction` | Reduce image noise |
| `pixellate` | Apply pixellation effect |
| `bloom` | Add bloom/glow effect |
| `edges` | Detect and highlight edges |
| `comic_effect` | Apply comic book effect |
| `crystallize` | Apply crystallize effect |
| `pointillize` | Apply pointillism effect |

### Region Operations

| Tool | Description |
|------|-------------|
| `crop` | Crop image to a region |
| `resize` | Resize image (fit, fill, stretch) |
| `rotate` | Rotate image by degrees |
| `flip` | Flip image horizontally or vertically |

### Composite

| Tool | Description |
|------|-------------|
| `composite` | Composite an overlay image with 16 blend modes |

### Distortion

| Tool | Description |
|------|-------------|
| `bump_distortion` | Apply bump distortion |
| `twirl_distortion` | Apply twirl distortion |

### Batch & Utilities

| Tool | Description |
|------|-------------|
| `batch_process` | Apply operations to multiple images at once |
| `undo` | Undo last operation |
| `get_preview` | Get base64-encoded PNG preview |
| `list_filters` | List available Core Image filters |
| `filter_info` | Get details about a specific filter |

## License

MIT
