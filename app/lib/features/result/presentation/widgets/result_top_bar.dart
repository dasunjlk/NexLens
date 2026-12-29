import 'package:material_ui/material_ui.dart';

class ResultTopBar extends StatelessWidget implements PreferredSizeWidget {
  final VoidCallback? onBackPressed;
  final VoidCallback? onSwitchDomain;
  final bool isSwitchingDomain;

  const ResultTopBar({
    super.key,
    this.onBackPressed,
    this.onSwitchDomain,
    this.isSwitchingDomain = false,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AppBar(
      backgroundColor: theme.colorScheme.surface,
      elevation: 0,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_ios_new, size: 20),
        onPressed: onBackPressed ?? () => Navigator.of(context).maybePop(),
      ),
      title: Text(
        'Result',
        style: TextStyle(
          color: theme.colorScheme.onSurface,
          fontSize: 18,
          fontWeight: FontWeight.w600,
        ),
      ),
      centerTitle: false,
      actions: [
        if (onSwitchDomain != null)
          PopupMenuButton<String>(
            key: const Key('result-overflow-menu'),
            enabled: !isSwitchingDomain,
            tooltip: 'More options',
            icon: const Icon(Icons.more_vert),
            onSelected: (value) {
              if (value == 'switch_domain') {
                onSwitchDomain?.call();
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem<String>(
                key: Key('result-switch-domain-item'),
                value: 'switch_domain',
                child: Text('Wrong type? Switch domain'),
              ),
            ],
          ),
      ],
    );
  }
}
