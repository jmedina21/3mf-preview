# 3mfPreview — Quick Look extension for `.3mf` files

**Date:** 2026-06-13
**Status:** Approved

## Problem

`.3mf` files (Bambu Studio / MakerWorld 3D print projects) show only the
associated slicer app's generic icon in Finder. The user can't tell files apart
without opening them. Each file *does* contain a rendered preview image; macOS
just doesn't know how to extract it.

## Goal

Make Finder display each `.3mf` file's embedded render — both as the
icon/thumbnail (icon, column, gallery views) and as the spacebar Quick Look
preview — automatically, for all `.3mf` files including future downloads.

## Approach

A minimal macOS host app, `3mfPreview.app`, containing two app extensions that
share one extraction core.

| Component | Type | Job |
|---|---|---|
| Thumbnail extension | `QLThumbnailProvider` | Finder icon/thumbnail |
| Preview extension | `QLPreviewProvider` | Spacebar Quick Look |
| `ThreeMFThumbnail` | Shared Swift code | Extract best embedded PNG from the `.3mf` zip |

### Thumbnail selection order (first match wins)

1. `Auxiliaries/.thumbnails/thumbnail_middle.png` — large render (~680×680)
2. `Auxiliaries/.thumbnails/thumbnail_3mf.png`
3. `Metadata/thumbnail.png` — OPC-standard thumbnail
4. `Metadata/plate_1.png` — first build-plate render

### Technical choices

- **Zip reading:** self-contained minimal zip reader using Apple's `Compression`
  framework (parse EOCD → central directory → local header → inflate). No
  external dependencies; app extensions are sandboxed and cannot shell out to
  `unzip`. Must handle both stored (method 0) and deflated (method 8) entries.
- **File-type binding:** host app declares a UTType for the `3mf` filename
  extension conforming to `public.zip-archive`; both extensions list it in
  `QLSupportedContentTypes`.
- **Build:** `build.sh` driving `xcodebuild`; output to `/Applications`; then
  `lsregister` to register the extensions with Quick Look.
- **Signing:** ad-hoc (`-`) for local use. Fallback: personal "Apple
  Development" identity if macOS refuses to load the ad-hoc extension.

### Out of scope (YAGNI)

- Interactive 3D rotation / model parsing
- Settings UI, preferences
- Distribution / notarization (local-machine use only)

## Success criteria

1. After install + `lsregister`, Finder shows the embedded render as the icon
   for `.3mf` files in `~/3d_prints/`.
2. Spacebar Quick Look shows the render.
3. Works on a freshly downloaded `.3mf` without re-running anything.
4. Verified end-to-end on the user's machine before declaring done.
