import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../capture/presentation/capture_screen.dart';
import '../providers/auth_provider.dart';

class LoginScreen extends AuthScreen {
  const LoginScreen({super.key}) : super(registering: false);
}

class RegisterScreen extends AuthScreen {
  const RegisterScreen({super.key}) : super(registering: true);
}

class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key, required this.registering});

  final bool registering;

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _obscurePassword = true;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(authProvider, (_, next) {
      if (next.status == AuthStatus.authenticated) {
        Navigator.of(context).pushReplacementNamed('/capture');
      }
    });
    final state = ref.watch(authProvider);
    final loading = state.status == AuthStatus.loading;
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              children: [
                Text(
                  widget.registering ? 'Create account' : 'Welcome back',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: AppSpacing.lg),
                if (state.errorMessage case final message?)
                  Container(
                    color: colors.errorContainer,
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Text(
                      message,
                      style: TextStyle(color: colors.onErrorContainer),
                    ),
                  ),
                AppTextField(
                  key: const Key('auth-email'),
                  controller: _email,
                  labelText: 'Email',
                  keyboardType: TextInputType.emailAddress,
                  prefixIcon: const Icon(Icons.email_outlined),
                  errorText: state.emailError,
                  onChanged: _clearErrors,
                ),
                const SizedBox(height: AppSpacing.md),
                AppTextField(
                  key: const Key('auth-password'),
                  controller: _password,
                  labelText: 'Password',
                  obscureText: _obscurePassword,
                  prefixIcon: const Icon(Icons.lock_outline),
                  errorText: state.passwordError,
                  onChanged: _clearErrors,
                  suffixIcon: IconButton(
                    key: const Key('auth-password-toggle'),
                    tooltip: _obscurePassword
                        ? 'Show password'
                        : 'Hide password',
                    onPressed: () => setState(
                      () => _obscurePassword = !_obscurePassword,
                    ),
                    icon: Icon(
                      _obscurePassword
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                AppButton(
                  key: const Key('auth-submit'),
                  label: widget.registering ? 'Register' : 'Sign in',
                  onPressed: loading ? null : _submit,
                ),
                if (loading) ...[
                  const SizedBox(height: AppSpacing.sm),
                  const LinearProgressIndicator(
                    key: Key('auth-loading-indicator'),
                  ),
                ],
                TextButton(
                  onPressed: loading
                      ? null
                      : () {
                          ref.read(authProvider.notifier).clearErrors();
                          Navigator.of(context).pushReplacementNamed(
                            widget.registering
                                ? '/login'
                                : '/register',
                          );
                        },
                  child: Text(
                    widget.registering
                        ? 'Sign in instead'
                        : 'Create account',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _submit() {
    unawaited(
      ref
          .read(authProvider.notifier)
          .authenticate(_email.text.trim(), _password.text),
    );
  }

  void _clearErrors(String _) => ref.read(authProvider.notifier).clearErrors();
}
