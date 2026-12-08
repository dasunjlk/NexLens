# Responsive UI Conventions (Flutter)

Guidance for building NexLens screens that adapt to Android phones and tablets
in portrait and landscape. Capture is the reference implementation.

## Material 3 window size classes

| Class | Width (logical px) |
|---|---|
| Compact | `< 600` |
| Medium | `600` … `839` |
| Expanded | `≥ 840` |

Tokens live in `AppBreakpoints` (`compactMax`, `mediumMax`, `contentMaxWidth`).

Capture resolves its layout from **orientation only** via `resolveCaptureLayout`:

| Viewport example | Layout |
|---|---|
| 360×800 | Phone portrait |
| 800×360 | Phone landscape |
| 600×960 / 820×1180 | Tablet portrait |
| 960×600 / 1180×820 | Tablet landscape |

## Capture chrome

Portrait uses the same preview, mode pill, shutter controls and labeled bottom bar
at every width. Landscape uses the same preview, horizontal bottom mode pill,
icons-only navigation rail and separate three-button control column at every width.
Tablet-sized windows receive only a mild control-size increase.

Shared dark widgets under `app/lib/features/capture/presentation/widgets/`:

- `CameraPreviewStage` — full-bleed preview + centered reticle
- `CameraTopBar` — transparent title + `FlashButton`
- `ModeSelector` — pill track (horizontal or vertical)
- `ShutterControls` — gallery / shutter / flip with `compact` / `large` sizing
- `AppNavigation` — dark `NavigationBar` or `NavigationRail`

Reticle size: `clamp(min(w, h) * 0.4, 120, 280)`.
In landscape, the horizontal mode pill is bottom-centered over the preview with
12dp bottom padding; the reticle remains centered and scaled to the preview.
The separate right control column contains only gallery, shutter and camera-flip
controls. The capture screen uses transparent edge-to-edge system bars; rail,
control-panel and bottom-navigation backgrounds extend behind their insets while
interactive content observes the corresponding safe-area padding. Landscape
rail and control content use equal 72dp widths on phones (80dp on tablets), with
left/right cutout insets added outside those widths.

## Building blocks for future screens

1. `LayoutBuilder` + `MediaQuery.sizeOf` for width class
2. `OrientationBuilder` / orientation only for chrome arrangement
3. `ResponsiveLayout` for simple mobile vs tablet shells
4. `SafeArea`, `Expanded` / `Flexible`, `ConstrainedBox`, `FittedBox`
5. Cap readable content at `contentMaxWidth` on large widths

## Do not

- Hard-code device product names or fixed phone/tablet pixel sizes
- Assume tablets are always landscape
- Mix navigation destinations into camera-control columns
- Use light chrome on the dark camera surface
