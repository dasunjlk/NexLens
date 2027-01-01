import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_breakpoints.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/responsive_layout.dart';
import '../../auth/providers/auth_provider.dart';
import '../../consent/providers/consent_provider.dart';

class UserPreferences {
  const UserPreferences({
    this.saveHistoryLocally = true,
    this.showConfidenceScores = true,
  });

  final bool saveHistoryLocally;
  final bool showConfidenceScores;

  UserPreferences copyWith({
    bool? saveHistoryLocally,
    bool? showConfidenceScores,
  }) => UserPreferences(
    saveHistoryLocally: saveHistoryLocally ?? this.saveHistoryLocally,
    showConfidenceScores: showConfidenceScores ?? this.showConfidenceScores,
  );
}

final preferencesStorageProvider = Provider<FlutterSecureStorage>(
  (ref) => const FlutterSecureStorage(),
);

class PreferencesController extends Notifier<UserPreferences> {
  static const _saveHistoryKey = 'nexlens.pref.save_history';
  static const _showConfidenceKey = 'nexlens.pref.show_confidence';

  @override
  UserPreferences build() {
    unawaited(_load());
    return const UserPreferences();
  }

  Future<void> _load() async {
    try {
      final storage = ref.read(preferencesStorageProvider);
      final saveHistory = await storage.read(key: _saveHistoryKey);
      final showConfidence = await storage.read(key: _showConfidenceKey);
      state = UserPreferences(
        saveHistoryLocally: saveHistory != 'false',
        showConfidenceScores: showConfidence != 'false',
      );
    } on Object {
      // Fall back to defaults if platform storage is unavailable.
    }
  }

  Future<void> setSaveHistoryLocally(bool value) async {
    state = state.copyWith(saveHistoryLocally: value);
    try {
      await ref
          .read(preferencesStorageProvider)
          .write(key: _saveHistoryKey, value: '$value');
    } on Object {
      // Best-effort persistence.
    }
  }

  Future<void> setShowConfidenceScores(bool value) async {
    state = state.copyWith(showConfidenceScores: value);
    try {
      await ref
          .read(preferencesStorageProvider)
          .write(key: _showConfidenceKey, value: '$value');
    } on Object {
      // Best-effort persistence.
    }
  }
}

final preferencesProvider =
    NotifierProvider<PreferencesController, UserPreferences>(
      PreferencesController.new,
    );

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final prefs = ref.watch(preferencesProvider);
    final colors = Theme.of(context).colorScheme;
    final email = authState.session?.email ?? 'Signed in user';

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: SafeArea(
        child: ResponsiveLayout(
          maxTabletWidth: AppBreakpoints.contentMaxWidth,
          mobile: ListView(
            padding: const EdgeInsets.all(AppSpacing.md),
            children: [
              if (authState.errorMessage case final error?)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.md),
                  child: Container(
                    color: colors.errorContainer,
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Text(
                      error,
                      style: TextStyle(color: colors.onErrorContainer),
                    ),
                  ),
                ),
              if (authState.infoMessage case final info?)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.md),
                  child: Container(
                    color: colors.primaryContainer,
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Text(
                      info,
                      style: TextStyle(color: colors.onPrimaryContainer),
                    ),
                  ),
                ),
              Text('Account', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: AppSpacing.xs),
              ListTile(
                leading: const Icon(Icons.person_outline),
                title: Text(email),
                subtitle: const Text('Authenticated via Supabase'),
              ),
              ListTile(
                key: const Key('settings-update-password'),
                leading: const Icon(Icons.lock_reset_outlined),
                title: const Text('Update password'),
                subtitle: const Text('Change your account password'),
                enabled: !_busy,
                onTap: _busy ? null : _showUpdatePasswordDialog,
              ),
              const Divider(),
              Text(
                'Preferences',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              SwitchListTile(
                key: const Key('settings-pref-save-history'),
                title: const Text('Save captures to local history'),
                subtitle: const Text(
                  'Store recognition results on this device only',
                ),
                value: prefs.saveHistoryLocally,
                onChanged: _busy
                    ? null
                    : (val) => ref
                          .read(preferencesProvider.notifier)
                          .setSaveHistoryLocally(val),
              ),
              SwitchListTile(
                key: const Key('settings-pref-show-confidence'),
                title: const Text('Show confidence scores'),
                subtitle: const Text(
                  'Display domain routing confidence in results',
                ),
                value: prefs.showConfidenceScores,
                onChanged: _busy
                    ? null
                    : (val) => ref
                          .read(preferencesProvider.notifier)
                          .setShowConfidenceScores(val),
              ),
              Builder(
                builder: (context) {
                  final consentAsync = ref.watch(trainingConsentProvider);
                  final isGranted =
                      consentAsync.asData?.value?.isActive ?? false;
                  final userId = authState.session?.email ?? '';
                  return SwitchListTile(
                    key: const Key('settings-pref-training-consent'),
                    title: const Text('Contribute images for model training'),
                    subtitle: const Text(
                      'Opt-in only; EXIF metadata stripped before upload. Revoke anytime.',
                    ),
                    value: isGranted,
                    onChanged: (_busy || consentAsync.isLoading)
                        ? null
                        : (val) async {
                            final notifier = ref.read(
                              trainingConsentProvider.notifier,
                            );
                            if (val) {
                              if (userId.isEmpty) return;
                              final confirmed = await showDialog<bool>(
                                context: context,
                                builder: (dialogContext) => AlertDialog(
                                  title: const Text('Training image consent'),
                                  content: const Text(
                                    'Share metadata-free images to help improve NexLens '
                                    'recognition models. You can revoke consent anytime.',
                                  ),
                                  actions: [
                                    TextButton(
                                      onPressed: () =>
                                          Navigator.pop(dialogContext, false),
                                      child: const Text('Decline'),
                                    ),
                                    FilledButton(
                                      onPressed: () =>
                                          Navigator.pop(dialogContext, true),
                                      child: const Text('Agree'),
                                    ),
                                  ],
                                ),
                              );
                              if (confirmed == true) {
                                await notifier.grant(
                                  id: 'consent-',
                                  userId: userId,
                                  policyVersion: 'v1.0',
                                );
                              }
                            } else {
                              await notifier.revoke();
                            }
                          },
                  );
                },
              ),
              const Divider(),
              ListTile(
                key: const Key('settings-sign-out'),
                leading: const Icon(Icons.logout),
                title: const Text('Sign out'),
                enabled: !_busy,
                onTap: _busy ? null : _signOut,
              ),
              ListTile(
                key: const Key('settings-delete-account'),
                leading: Icon(Icons.delete_forever, color: colors.error),
                title: Text(
                  'Delete account',
                  style: TextStyle(color: colors.error),
                ),
                subtitle: const Text(
                  'Permanently delete cloud account and all local data',
                ),
                enabled: !_busy,
                onTap: _busy ? null : _confirmDeleteAccount,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showUpdatePasswordDialog() async {
    final config = ref.read(authConfigProvider);
    final newPassword = await showDialog<String>(
      context: context,
      builder: (_) =>
          _UpdatePasswordDialog(minLength: config.minPasswordLength),
    );
    if (newPassword == null || !mounted) return;
    setState(() => _busy = true);
    await ref
        .read(authProvider.notifier)
        .updateCredentials(password: newPassword);
    if (mounted) {
      setState(() => _busy = false);
    }
  }

  Future<void> _signOut() async {
    setState(() => _busy = true);
    await ref.read(authProvider.notifier).signOut();
    if (!mounted) return;
    await Navigator.of(context).pushNamedAndRemoveUntil('/login', (_) => false);
  }

  Future<void> _confirmDeleteAccount() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete account?'),
        content: const Text(
          'This will permanently delete your Supabase account and remove all '
          'local captures, history, conversations, and image files on this device.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            key: const Key('settings-confirm-delete'),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _busy = true);
    final deleted = await ref.read(authProvider.notifier).deleteAccount();
    if (!mounted) return;
    setState(() => _busy = false);
    if (deleted) {
      await Navigator.of(context)
          .pushNamedAndRemoveUntil('/login', (_) => false);
    }
  }
}

class _UpdatePasswordDialog extends StatefulWidget {
  const _UpdatePasswordDialog({required this.minLength});

  final int minLength;

  @override
  State<_UpdatePasswordDialog> createState() => _UpdatePasswordDialogState();
}

class _UpdatePasswordDialogState extends State<_UpdatePasswordDialog> {
  final _controller = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Update password'),
      content: AppTextField(
        key: const Key('settings-new-password'),
        controller: _controller,
        labelText: 'New password',
        obscureText: true,
        errorText: _error,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: const Key('settings-save-password'),
          onPressed: () {
            final candidate = _controller.text;
            final validationError = validatePasswordStrength(
              candidate,
              minLength: widget.minLength,
            );
            if (validationError != null) {
              setState(() => _error = validationError);
              return;
            }
            Navigator.pop(context, candidate);
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}
