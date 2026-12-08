import 'package:material_ui/material_ui.dart';

import 'capture_colors.dart';

class FlashButton extends StatelessWidget {
  final bool isFlashOn;
  final VoidCallback onToggle;
  final double size;

  const FlashButton({
    super.key,
    required this.isFlashOn,
    required this.onToggle,
    this.size = 40,
  });

  @override
  Widget build(BuildContext context) {
    final bg = isFlashOn
        ? CaptureColors.flashOn
        : CaptureColors.surfaceElevated;
    final fg = isFlashOn ? Colors.black87 : CaptureColors.onSurface;

    return Semantics(
      button: true,
      label: isFlashOn ? 'Turn flash off' : 'Turn flash on',
      child: Tooltip(
        message: isFlashOn ? 'Flash on' : 'Flash off',
        child: Material(
          color: bg,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            onTap: onToggle,
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              width: size,
              height: size,
              child: Icon(
                isFlashOn ? Icons.flash_on : Icons.flash_off,
                color: fg,
                size: size * 0.5,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
