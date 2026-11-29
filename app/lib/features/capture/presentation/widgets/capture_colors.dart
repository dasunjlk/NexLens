import 'package:material_ui/material_ui.dart';

/// Shared dark capture chrome tokens (WCAG AA friendly on black surfaces).
abstract class CaptureColors {
  static const Color cameraBackground = Color(0xFF121212);
  static const Color scaffold = cameraBackground;
  static const Color preview = cameraBackground;
  static const Color surface = Color(0xFF1C1B1F);
  static const Color surfaceElevated = Color(0xFF2B2930);
  static const Color onSurface = Color(0xFFFFFFFF);
  static const Color onSurfaceMuted = Color(0xFFCAC4D0);
  static const Color pillTrack = Color(0xCC1C1B1F);
  static const Color pillSelected = Color(0xFFFFFFFF);
  static const Color pillSelectedLabel = Color(0xFF1C1B1F);
  static const Color accent = Color(0xFFD0BCFF);
  static const Color flashOn = Color(0xFFFFC107);
}
