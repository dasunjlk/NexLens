import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart' hide LoadingIndicator;

import '../../../core/errors/error_message_mapper.dart';
import '../../../core/theme/app_breakpoints.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/loading_indicator.dart';
import '../../../core/widgets/responsive_layout.dart';
import '../../result/presentation/result_screen.dart';
import '../domain/history_item.dart';
import '../providers/history_provider.dart';
import 'widgets/history_item_card.dart';

class HistoryScreen extends ConsumerWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final historyAsync = ref.watch(historyProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('History'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh history',
            onPressed: () => ref.read(historyProvider.notifier).refresh(),
          ),
        ],
      ),
      body: SafeArea(
        child: ResponsiveLayout(
          maxTabletWidth: AppBreakpoints.contentMaxWidth,
          mobile: historyAsync.when(
            loading: () =>
                const LoadingIndicator(message: 'Loading history...'),
            error: (error, _) => _HistoryErrorView(
              message: ErrorMessageMapper.toStorageMessage(
                error,
                fallback:
                    'Your saved history could not be loaded. Please try again.',
              ),
              onRetry: () => ref.read(historyProvider.notifier).refresh(),
            ),
            data: (items) {
              if (items.isEmpty) {
                return _EmptyHistoryView(
                  onReturnToCamera: () => Navigator.maybePop(context),
                );
              }

              return RefreshIndicator(
                onRefresh: () => ref.read(historyProvider.notifier).refresh(),
                child: ListView.separated(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  itemCount: items.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: AppSpacing.sm),
                  itemBuilder: (context, index) {
                    final item = items[index];
                    return HistoryItemCard(
                      item: item,
                      onTap: () => _openDetail(context, item),
                      onDelete: () => _confirmDelete(context, ref, item),
                    );
                  },
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  void _openDetail(BuildContext context, HistoryItem item) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            ResultScreen(result: item.result, imagePath: item.imagePath),
      ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    HistoryItem item,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete from history?'),
        content: Text(
          'Remove "${item.displayTitle}" and its saved result from this device?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await ref.read(historyProvider.notifier).deleteItem(item.captureId);
      } catch (e) {
        if (!context.mounted) {
          return;
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              ErrorMessageMapper.toStorageMessage(
                e,
                fallback:
                    'Unable to delete this history item. Please try again.',
              ),
            ),
          ),
        );
      }
    }
  }
}

class _EmptyHistoryView extends StatelessWidget {
  const _EmptyHistoryView({required this.onReturnToCamera});

  final VoidCallback onReturnToCamera;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.history,
              size: 64,
              color: theme.colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'No recognition history yet',
              style: theme.textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Capture an image to save and revisit your results here.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.lg),
            FilledButton.icon(
              onPressed: onReturnToCamera,
              icon: const Icon(Icons.camera_alt_outlined),
              label: const Text('Back to Camera'),
            ),
          ],
        ),
      ),
    );
  }
}

class _HistoryErrorView extends StatelessWidget {
  const _HistoryErrorView({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline, size: 48, color: theme.colorScheme.error),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Unable to load history',
              style: theme.textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              message,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.md),
            FilledButton(onPressed: onRetry, child: const Text('Retry')),
          ],
        ),
      ),
    );
  }
}
