# 3mfPreview

Quick Look thumbnails and previews for `.3mf` files (Bambu Studio / MakerWorld
3D-print projects) in macOS Finder.

`.3mf` files embed a rendered preview image, but macOS doesn't know how to read
it — so Finder shows only the slicer app's generic icon. This adds a Quick Look
**Thumbnail** extension (Finder icons) and **Preview** extension (spacebar) that
extract and show that embedded render, for every `.3mf` file including ones you
download later.

![Finder showing 3mf thumbnails](docs/finder-thumbnails.png)
![Finder showing 3mf thumbnails](docs/finder-thumbnails2.png)

## Install

```sh
./build.sh      # compiles 3mfPreview.app into ./build
./install.sh    # copies to /Applications, registers, refreshes caches
```

Requires Xcode command-line tools and a code-signing identity (Apple Development
or Developer ID) — macOS will **not** register ad-hoc-signed Quick Look
extensions. `build.sh` auto-selects an identity; override with
`SIGN_ID="<identity>" ./build.sh`.

Existing Finder icons may take a moment to refresh. To force it:
`killall Finder`.

## How it works

| Piece                               | Role                                                                                                                                                                          |
| ----------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `src/Shared/ThreeMFThumbnail.swift` | Opens the `.3mf` (a zip) and extracts the best embedded PNG. Self-contained zip reader using Apple's `Compression` framework — no dependencies, works inside the App Sandbox. |
| `src/Thumbnail/`                    | `QLThumbnailProvider` — the Finder icon/thumbnail.                                                                                                                            |
| `src/Preview/`                      | `QLPreviewProvider` — the spacebar Quick Look preview.                                                                                                                        |
| `src/Host/`                         | Minimal host app that carries the extensions and declares the `.3mf` UTType.                                                                                                  |

Thumbnail source, first match wins:
`Auxiliaries/.thumbnails/thumbnail_middle.png` → `thumbnail_3mf.png` →
`Metadata/thumbnail.png` → `Metadata/plate_1.png`, then any embedded PNG.

## Notes / gotchas

- **App Sandbox entitlement is mandatory.** `pkd` silently refuses to register
  Quick Look extensions without `com.apple.security.app-sandbox`
  (`src/extension.entitlements`).
- **Reply context is in pixels.** `QLThumbnailReply(contextSize:)` gives a
  drawing context whose user space is `contextSize × request.scale`, so the
  thumbnail is drawn at the pixel size to fill it.
- `.3mf` had no declared system UTType (resolved to a dynamic, data-only type);
  the host app exports `com.threemfpreview.threemf` conforming to
  `public.zip-archive`.

## Uninstall

```sh
rm -rf /Applications/3mfPreview.app
killall Finder pkd
```
