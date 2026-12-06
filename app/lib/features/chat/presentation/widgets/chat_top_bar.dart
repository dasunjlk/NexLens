import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_spacing.dart';

class ChatTopBar extends StatelessWidget implements PreferredSizeWidget {
  final VoidCallback? onBackPressed;
  final VoidCallback? onMicPressed;

  const ChatTopBar({super.key, this.onBackPressed, this.onMicPressed});

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return AppBar(
      backgroundColor: theme.scaffoldBackgroundColor,
      elevation: 0,
      leading: Padding(
        padding: const EdgeInsets.all(AppSpacing.sm),
        child: CircleAvatar(
          backgroundColor: colorScheme.surfaceContainerHighest,
          child: IconButton(
            tooltip: 'Back',
            icon: Icon(
              Icons.arrow_back_ios_new,
              color: colorScheme.onSurface,
              size: 18,
            ),
            onPressed: onBackPressed ?? () => Navigator.of(context).maybePop(),
          ),
        ),
      ),
      title: Text(
        'Chat',
        style: theme.textTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.bold,
        ),
      ),
      centerTitle: true,
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 12),
          child: CircleAvatar(
            backgroundColor: colorScheme.surfaceContainerHighest,
            child: IconButton(
              tooltip: 'Voice input',
              icon: Icon(
                Icons.mic_none_rounded,
                color: onMicPressed != null
                    ? colorScheme.onSurface
                    : colorScheme.onSurfaceVariant,
                size: 20,
              ),
              onPressed: onMicPressed,
            ),
          ),
        ),
      ],
    );
  }
}
