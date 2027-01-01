import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_spacing.dart';
import '../../auth/providers/auth_provider.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;
  late Future<void> _restoreFuture;
  final Completer<void> _animationCompleter = Completer<void>();
  bool _navigated = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2500),
    );

    _animation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));

    _controller.addStatusListener(_onAnimationStatus);
    _restoreFuture = ref.read(authProvider.notifier).restoreSession();
    unawaited(_navigateAfterSplash());
    _controller.forward();
  }

  void _onAnimationStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed &&
        !_animationCompleter.isCompleted) {
      _animationCompleter.complete();
    }
  }

  Future<void> _navigateAfterSplash() async {
    await Future.wait<void>([_animationCompleter.future, _restoreFuture]);
    if (!mounted || _navigated) return;
    _navigated = true;

    final authState = ref.read(authProvider);
    final route = authState.status == AuthStatus.authenticated
        ? '/capture'
        : '/login';
    await Navigator.of(context).pushReplacementNamed(route);
  }

  @override
  void dispose() {
    _controller.removeStatusListener(_onAnimationStatus);
    if (!_animationCompleter.isCompleted) {
      _animationCompleter.complete();
    }
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final shortest = math.min(
              constraints.maxWidth,
              constraints.maxHeight,
            );
            final progressWidth = (shortest * 0.55).clamp(160.0, 280.0);
            final gap = (constraints.maxHeight * 0.12).clamp(
              AppSpacing.xl.toDouble(),
              AppSpacing.xl * 6,
            );
            final titleSize = (shortest * 0.09).clamp(28.0, 40.0);

            return Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: math.min(constraints.maxWidth, 480),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'NexLens',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.displayLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: colorScheme.onSurface,
                        fontSize: titleSize,
                      ),
                    ),
                    SizedBox(height: gap),
                    SizedBox(
                      width: progressWidth,
                      child: AnimatedBuilder(
                        animation: _animation,
                        builder: (context, child) {
                          return ClipRRect(
                            borderRadius: BorderRadius.circular(3),
                            child: LinearProgressIndicator(
                              value: _animation.value,
                              color: colorScheme.onSurface,
                              backgroundColor:
                                  colorScheme.surfaceContainerHighest,
                              minHeight: 6,
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
