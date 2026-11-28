---
title: T019 Camera Capture Screen — Study Note
task_id: T019
sprint: SP01
branch: Task/T019-capture-screen
owner: Isira
status: done
version: 0.2
last_updated: 2026-11-28
related_docs: [../design.md, ../setup.md, ../task.md, ../changelog.md, ../screens/responsive-ui.md]
requirements: ["Camera preview, framing box, mode pills, action controls, tablet responsive layout, splash screen"]
interfaces: [I1]
---

# T019 Camera Capture Screen

## 1. Purpose
- T019 provides the primary camera viewfinder, single-frame capture, framing target box, mode selector pills, responsive navigation, and app splash screen for Subsystem SS1 (*Capture and On-device Perception*).
- It supports both mobile phone and tablet form factors in portrait and landscape orientations.

## 2. Scope
- In scope:
  - `SplashScreen` with NexLens title and 0% to 100% green linear progress bar, smoothly transitioning to `CaptureScreen`.
  - Full-bleed camera viewfinder layout (`CameraPreviewStage`) with a corner bracket target overlay (`ViewfinderOverlay`).
  - Capture controls: `CameraTopBar`, `FlashButton`, `ModeSelector` pills (`Single`, `Multi`, `Video`, `Scan`), and `ShutterControls` (gallery picker, shutter ring, switch camera).
  - Responsive navigation: `AppNavigation` rendering bottom bar on mobile phone viewports (`< 600dp`) and side `NavigationRail` on tablet viewports (`>= 600dp`).
  - State management: Riverpod `NotifierProvider` (`captureProvider`) managing mode selection, flash state, and mock capture handoff.
  - Widget tests covering `SplashScreen` and `CaptureScreen` across phone and tablet viewports.
- Out of scope: Backend API proxy integration or local database persistence (handled in T013/T016/T031/T032).

## 3. Concepts and How It Works
- **App Launch Flow:** `main.dart` initializes `NexLensApp` with `SplashScreen` as the home widget. After a 2.5-second 0-to-100% progress animation, it transitions seamlessly to `CaptureScreen`.
- **Responsive Layout Architecture:** Built using `ResponsiveLayout` and `AppBreakpoints`. On mobile phones (`< 600dp`), controls float over the full-bleed camera feed with a bottom navigation bar. On tablets (`>= 600dp`), a side `NavigationRail` is displayed with constrained control boxes to prevent layout stretching.
- **State Management:** Riverpod 3.x `Notifier<CaptureState>` holds camera configuration (`activeMode`, `isFlashOn`, `isFrontCamera`, `isCapturing`).
- **Commit History Breakdown (Branch `32-t019-camera-capture-screen`):**
  - `e15a1a4` — `feat(ui): add splash screen with NexLens title and green linear progress bar`
  - `43832c4` — `feat(capture): add capture mode model and Riverpod captureNotifier`
  - `53196cc` — `test(capture): add widget tests`
  - `222ef17` — `feat(ui): add responsive layouts for phone/tablet portrait and landscape`
  - `56baa62` — `refactor(camera): make camera screen responsive across phone and tablet`
  - `5512a89` — `fix(capture): make camera layouts responsive`

## 4. Inputs and Outputs
| Direction | Name | Format / type | Size / range | Notes |
|---|---|---|---|---|
| In | Shutter tap / Gallery pick | UI Event | N/A | Triggers camera capture simulation or file picker |
| Out | Processed image path | String / File | Max 1920x1080 JPEG | Image path passed to recognition pipeline |

## 5. Decision
- **Chosen approach:** Pure Flutter capture shell with Riverpod state management, animated splash screen, responsive phone/tablet layouts, and corner bracket painter overlay.
- **Reason:** Guarantees instant execution on all emulators and devices, 100% testability, clean responsive design, and smooth handoff to downstream recognition tasks (`T032`).

## 6. Verification and Evidence
- `dart format .` — verified clean formatting across all Dart files.
- `flutter analyze` — passed; 0 errors, 0 warnings.
- `flutter test` — passed all unit and widget tests (17/17 tests passing) across phone (`400x800`) and tablet (`1000x800`) viewports.
