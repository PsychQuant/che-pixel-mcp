# Vision

## What This Is

A native raster image manipulation server that gives AI agents a professional photo editing workflow. Open, filter, composite, and export images with the same precision you'd expect from a desktop image editor, but driven entirely by programmatic commands.

## Design Philosophy

- **Local-first.** All operations run on your machine via Core Image. No external API calls, no cloud dependencies.
- **Deterministic.** Every filter parameter, crop region, and color adjustment is explicitly specified. No AI guessing.
- **Batch-native.** Apply the same filter chain to an entire folder of images. Resize for every platform in one command. Generate thumbnails at scale.
- **Composable.** Simple operations (filters, crops, composites) chain into complex pipelines. The same building blocks that adjust a single photo can process an entire asset library.

## What It Replaces

For many common image editing tasks, a full desktop application is overkill:
- Batch resizing and format conversion
- Applying consistent color adjustments across photo sets
- Compositing badges, watermarks, or overlays
- Generating thumbnails and social media variants
- Removing backgrounds and applying masks
- Applying artistic filters and effects

These workflows are faster and more repeatable when driven by commands rather than mouse clicks.

## What It Does Not Replace

Complex retouching with fine brush control, generative inpainting, and interactive color grading with live preview still benefit from a dedicated GUI tool.

## Architecture

```
PixelDocument         ← wraps CIImage pipeline
├── FilterChain       ← sequential Core Image filters
├── RegionOps         ← crop, composite, mask, blend
├── ColorOps          ← levels, curves, HSB, white balance
└── ExportEngine      ← CGImage → PNG, JPEG, TIFF, HEIC
```

All manipulation builds a CIImage pipeline. Rendering happens lazily at export time, which means filter chains are efficient regardless of length.
