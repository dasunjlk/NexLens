import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart' hide LoadingIndicator;

import '../../../../core/errors/error_message_mapper.dart';
import '../../../../core/widgets/loading_indicator.dart';
import '../../../../domain/pipeline/contracts.dart';
import '../../../text/pipeline/providers/text_pipeline_providers.dart';
import '../../domain/mock_result_data.dart';
import 'result_empty_state.dart';

/// Feature flags for SP04 capabilities (T056 Translation, T059 TTS).
/// Configured via `--dart-define` and disabled by default until SP04.
const bool _kEnableTranslationPicker = bool.fromEnvironment(
  'ENABLE_TRANSLATION_PICKER',
  defaultValue: false,
);
const bool _kEnableTtsPlayer = bool.fromEnvironment(
  'ENABLE_TTS_PLAYER',
  defaultValue: false,
);

class TextResultCard extends ConsumerStatefulWidget {
  final MockTextData? data;
  final UnifiedResult? result;

  const TextResultCard({super.key, this.data, this.result});

  @override
  ConsumerState<TextResultCard> createState() => _TextResultCardState();
}

class _TextResultCardState extends ConsumerState<TextResultCard> {
  int _selectedTab = 0; // 0: Transcript, 1: Translation, 2: Summary, 3: Explain
  String? _cachedSummary;
  String? _summaryError;
  bool _isLoadingSummary = false;
  int _summaryRequestToken = 0;
  String? _cachedExplanation;
  String? _explanationError;
  bool _isLoadingExplanation = false;
  int _explanationRequestToken = 0;

  @override
  void didUpdateWidget(covariant TextResultCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.result != oldWidget.result || widget.data != oldWidget.data) {
      _summaryRequestToken++;
      _cachedSummary = null;
      _summaryError = null;
      _isLoadingSummary = false;
      _explanationRequestToken++;
      _cachedExplanation = null;
      _explanationError = null;
      _isLoadingExplanation = false;
      if (_selectedTab == 2) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _selectedTab == 2) {
            _ensureSummaryLoaded();
          }
        });
      } else if (_selectedTab == 3) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _selectedTab == 3) {
            _ensureExplanationLoaded();
          }
        });
      }
    }
  }

  MockTextData? _resolvedData() {
    if (widget.result != null) {
      return MockTextData.fromResult(widget.result!);
    }
    return widget.data;
  }

  String? _sourceText(MockTextData data) {
    if (widget.result != null) {
      final raw = widget.result!.payload['transcription'];
      if (raw is String && raw.trim().isNotEmpty) {
        return raw.trim();
      }
      return null;
    }
    final fallback = data.transcript.isNotEmpty
        ? data.transcript
        : data.contentText;
    return fallback.trim().isNotEmpty ? fallback.trim() : null;
  }

  String? _effectiveSummary(MockTextData data) {
    if (data.summary.trim().isNotEmpty) {
      return data.summary.trim();
    }
    return _cachedSummary;
  }

  String? _effectiveExplanation(MockTextData data) {
    if (data.explanation.trim().isNotEmpty) {
      return data.explanation.trim();
    }
    return _cachedExplanation;
  }

  void _selectTab(int index) {
    setState(() => _selectedTab = index);
    if (index == 2) {
      _ensureSummaryLoaded();
    } else if (index == 3) {
      _ensureExplanationLoaded();
    }
  }

  void _ensureSummaryLoaded() {
    final data = _resolvedData();
    if (data == null ||
        _effectiveSummary(data) != null ||
        _isLoadingSummary ||
        _summaryError != null) {
      return;
    }
    final text = _sourceText(data);
    if (text == null) {
      return;
    }
    _requestSummary(text);
  }

  Future<void> _requestSummary(String text) async {
    final requestToken = ++_summaryRequestToken;
    setState(() {
      _isLoadingSummary = true;
      _summaryError = null;
    });

    try {
      final result = await ref
          .read(summarizationServiceProvider)
          .summarize(text);
      if (!mounted || requestToken != _summaryRequestToken) {
        return;
      }
      final summary = result.summary.trim();
      setState(() {
        _isLoadingSummary = false;
        if (summary.isEmpty) {
          _summaryError = 'The summary returned empty. Please try again.';
        } else {
          _cachedSummary = summary;
        }
      });
    } catch (error) {
      if (!mounted || requestToken != _summaryRequestToken) {
        return;
      }
      setState(() {
        _isLoadingSummary = false;
        _summaryError = ErrorMessageMapper.toSummaryMessage(error);
      });
    }
  }

  void _ensureExplanationLoaded() {
    final data = _resolvedData();
    if (data == null ||
        _effectiveExplanation(data) != null ||
        _isLoadingExplanation ||
        _explanationError != null) {
      return;
    }
    final text = _sourceText(data);
    if (text == null) {
      return;
    }
    _requestExplanation(text);
  }

  Future<void> _requestExplanation(String text) async {
    final requestToken = ++_explanationRequestToken;
    setState(() {
      _isLoadingExplanation = true;
      _explanationError = null;
    });

    try {
      final result = await ref.read(explanationServiceProvider).explain(text);
      if (!mounted || requestToken != _explanationRequestToken) {
        return;
      }
      final explanation = result.explanation.trim();
      setState(() {
        _isLoadingExplanation = false;
        if (explanation.isEmpty) {
          _explanationError =
              'The explanation returned empty. Please try again.';
        } else {
          _cachedExplanation = explanation;
        }
      });
    } catch (error) {
      if (!mounted || requestToken != _explanationRequestToken) {
        return;
      }
      setState(() {
        _isLoadingExplanation = false;
        _explanationError = ErrorMessageMapper.toExplanationMessage(error);
      });
    }
  }

  String _contentForSelectedTab(MockTextData data) {
    switch (_selectedTab) {
      case 0:
        return data.transcript.isNotEmpty ? data.transcript : data.contentText;
      case 1:
        return data.translation.isNotEmpty
            ? data.translation
            : data.contentText;
      case 2:
        return _effectiveSummary(data) ?? '';
      case 3:
        return _effectiveExplanation(data) ?? '';
      default:
        return data.contentText;
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = _resolvedData();
    if (data == null) {
      return const ResultEmptyState();
    }
    final theme = Theme.of(context);
    final surfaceColor = theme.colorScheme.surface;
    final dividerColor = theme.colorScheme.outlineVariant;
    final warnings = widget.result?.warnings ?? const <String>[];
    final copyText = _contentForSelectedTab(data);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (warnings.isNotEmpty) ...[
          Container(
            key: const Key('text-result-warnings-banner'),
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: theme.colorScheme.tertiaryContainer,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.warning_amber_rounded,
                  size: 18,
                  color: theme.colorScheme.onTertiaryContainer,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    warnings.join('\n'),
                    style: TextStyle(
                      fontSize: 13,
                      color: theme.colorScheme.onTertiaryContainer,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
        // Header Chip
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            'Text  ·  ${data.provider}',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Tab Pill Switcher (Transcript / Translation / Summary)
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Row(
            children: [
              _buildTabPill('Transcript', 0),
              _buildTabPill('Translation', 1),
              _buildTabPill('Summary', 2),
              _buildTabPill('Explain', 3),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Language Dropdown (SP04 T056) & Copy Button Row
        Row(
          mainAxisAlignment: _kEnableTranslationPicker
              ? MainAxisAlignment.start
              : MainAxisAlignment.end,
          children: [
            if (_kEnableTranslationPicker) ...[
              Expanded(
                child: Container(
                  key: const Key('text-language-picker'),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: surfaceColor,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: dividerColor),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          data.selectedLanguagePair,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(Icons.keyboard_arrow_down, size: 18),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
            ],
            OutlinedButton.icon(
              key: const Key('text-copy-button'),
              onPressed: copyText.isEmpty
                  ? null
                  : () async {
                      await Clipboard.setData(ClipboardData(text: copyText));
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context)
                        ..hideCurrentSnackBar()
                        ..showSnackBar(
                          const SnackBar(content: Text('Copied to clipboard')),
                        );
                    },
              icon: Icon(
                Icons.copy,
                size: 16,
                color: theme.colorScheme.onSurface,
              ),
              label: const Text('Copy'),
              style: OutlinedButton.styleFrom(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                side: BorderSide(color: dividerColor),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Text Content Container Card
        Container(
          padding: const EdgeInsets.all(16),
          width: double.infinity,
          decoration: BoxDecoration(
            color: surfaceColor,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: dividerColor),
          ),
          child: _buildContentBody(theme, data),
        ),

        // Audio TTS Player Bar (SP04 T059)
        if (_kEnableTtsPlayer) ...[
          const SizedBox(height: 16),
          Container(
            key: const Key('text-tts-player-bar'),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: surfaceColor,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: dividerColor),
            ),
            child: Row(
              children: [
                IconButton(
                  onPressed: () {},
                  icon: Icon(
                    Icons.play_arrow_rounded,
                    color: theme.colorScheme.primary,
                  ),
                ),
                Expanded(
                  child: Container(
                    height: 4,
                    decoration: BoxDecoration(
                      color: dividerColor,
                      borderRadius: BorderRadius.circular(2),
                    ),
                    child: FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      widthFactor: 0.33,
                      child: Container(
                        decoration: BoxDecoration(
                          color: theme.colorScheme.primary,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  data.audioTimestamp,
                  style: TextStyle(
                    fontSize: 12,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  Icons.pause,
                  size: 18,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 8),
                Icon(
                  Icons.stop,
                  size: 18,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildContentBody(ThemeData theme, MockTextData data) {
    if (_selectedTab == 2) {
      final summary = _effectiveSummary(data);
      if (summary != null) {
        return SelectableText(
          summary,
          style: TextStyle(
            fontSize: 15,
            height: 1.5,
            color: theme.colorScheme.onSurface,
          ),
        );
      }
      if (_isLoadingSummary) {
        return const Padding(
          padding: EdgeInsets.symmetric(vertical: 16),
          child: LoadingIndicator(
            key: Key('text-summary-loading'),
            message: 'Generating summary...',
          ),
        );
      }
      if (_summaryError != null) {
        final retryText = _sourceText(data);
        return Column(
          key: const Key('text-summary-error'),
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _summaryError!,
              style: TextStyle(fontSize: 14, color: theme.colorScheme.error),
            ),
            if (retryText != null) ...[
              const SizedBox(height: 12),
              OutlinedButton.icon(
                key: const Key('text-summary-retry-button'),
                onPressed: () => _requestSummary(retryText),
                icon: const Icon(Icons.refresh, size: 18),
                label: const Text('Retry'),
              ),
            ],
          ],
        );
      }
      return Text(
        'No text available to summarize.',
        key: const Key('text-summary-empty'),
        style: TextStyle(
          fontSize: 15,
          height: 1.5,
          color: theme.colorScheme.onSurfaceVariant,
        ),
      );
    }

    if (_selectedTab == 3) {
      final explanation = _effectiveExplanation(data);
      if (explanation != null) {
        return SelectableText(
          explanation,
          style: TextStyle(
            fontSize: 15,
            height: 1.5,
            color: theme.colorScheme.onSurface,
          ),
        );
      }
      if (_isLoadingExplanation) {
        return const Padding(
          padding: EdgeInsets.symmetric(vertical: 16),
          child: LoadingIndicator(
            key: Key('text-explain-loading'),
            message: 'Generating explanation...',
          ),
        );
      }
      if (_explanationError != null) {
        final retryText = _sourceText(data);
        return Column(
          key: const Key('text-explain-error'),
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _explanationError!,
              style: TextStyle(fontSize: 14, color: theme.colorScheme.error),
            ),
            if (retryText != null) ...[
              const SizedBox(height: 12),
              OutlinedButton.icon(
                key: const Key('text-explain-retry-button'),
                onPressed: () => _requestExplanation(retryText),
                icon: const Icon(Icons.refresh, size: 18),
                label: const Text('Retry'),
              ),
            ],
          ],
        );
      }
      return Text(
        'No text available to explain.',
        key: const Key('text-explain-empty'),
        style: TextStyle(
          fontSize: 15,
          height: 1.5,
          color: theme.colorScheme.onSurfaceVariant,
        ),
      );
    }

    return SelectableText(
      _contentForSelectedTab(data),
      style: TextStyle(
        fontSize: 15,
        height: 1.5,
        color: theme.colorScheme.onSurface,
      ),
    );
  }

  Widget _buildTabPill(String label, int index) {
    final isSelected = _selectedTab == index;
    final theme = Theme.of(context);
    return Expanded(
      child: GestureDetector(
        onTap: () => _selectTab(index),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: isSelected ? theme.colorScheme.surface : Colors.transparent,
            borderRadius: BorderRadius.circular(20),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 1,
            softWrap: false,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
              color: isSelected
                  ? theme.colorScheme.onSurface
                  : theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}
