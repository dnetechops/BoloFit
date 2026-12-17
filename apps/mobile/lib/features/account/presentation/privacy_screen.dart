import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/api/field_errors.dart';
import '../../../core/widgets/form_error_banner.dart';
import '../domain/privacy.dart';
import 'account_controller.dart';

/// Profile → Privacy & data: what we do with data, the full policy,
/// export, and account deletion.
class PrivacyScreen extends ConsumerStatefulWidget {
  const PrivacyScreen({super.key});

  @override
  ConsumerState<PrivacyScreen> createState() => _PrivacyScreenState();
}

class _PrivacyScreenState extends ConsumerState<PrivacyScreen> {
  bool _exporting = false;

  AccountController get _account => ref.read(accountControllerProvider);

  void _toast(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<void> _export() async {
    setState(() => _exporting = true);
    try {
      await _account.exportData();
    } on ApiException catch (e) {
      if (mounted) _toast(e.message);
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  Future<void> _openPolicy() async {
    if (!await _account.openPolicy() && mounted) {
      _toast('Could not open the browser.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Privacy & data')),
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 8),
        children: [
          for (final (title, body) in privacyPoints)
            ListTile(
              title: Text(title, style: theme.textTheme.titleSmall),
              subtitle: Text(body),
            ),
          ListTile(
            key: const Key('privacy-policy'),
            leading: const Icon(Icons.description_outlined),
            title: const Text('Read the full privacy policy'),
            trailing: const Icon(Icons.open_in_new),
            onTap: _openPolicy,
          ),
          const Divider(),
          ListTile(
            key: const Key('privacy-export'),
            leading: _exporting
                ? const SizedBox.square(
                    dimension: 24,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.download_outlined),
            title: const Text('Export my data'),
            subtitle: const Text(
              'A JSON file with your profile, everything you logged, your '
              'reminders and synced health data.',
            ),
            enabled: !_exporting,
            onTap: _export,
          ),
          ListTile(
            key: const Key('privacy-delete'),
            leading: Icon(
              Icons.delete_forever_outlined,
              color: theme.colorScheme.error,
            ),
            title: Text(
              'Delete account',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            subtitle: const Text(
              'Removes your account and all its data now. This cannot be '
              'undone.',
            ),
            onTap: () => showDialog<void>(
              context: context,
              builder: (_) => const DeleteAccountDialog(),
            ),
          ),
        ],
      ),
    );
  }
}

/// Asks for the password again, then deletes. On success the session ends
/// and the router goes to sign-in.
class DeleteAccountDialog extends ConsumerStatefulWidget {
  const DeleteAccountDialog({super.key});

  @override
  ConsumerState<DeleteAccountDialog> createState() =>
      _DeleteAccountDialogState();
}

class _DeleteAccountDialogState extends ConsumerState<DeleteAccountDialog> {
  final _password = TextEditingController();
  bool _busy = false;
  Object? _error;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _delete() async {
    if (_password.text.isEmpty) {
      setState(
        () => _error = const ValidationException('Enter your password', {
          'password': ['Enter your password'],
        }),
      );
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final account = ref.read(accountControllerProvider);
      final nav = Navigator.of(context);
      await account.deleteAccount(_password.text);
      nav.pop();
      await account.signOutDeleted();
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = e;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final banner = formErrorMessage(_error);
    final error = Theme.of(context).colorScheme.error;
    return AlertDialog(
      title: const Text('Delete your account?'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Your profile, meals, workouts, water, sleep, reminders and '
              'synced health data will be deleted for good. Export your data '
              'first if you want a copy.',
            ),
            const SizedBox(height: 16),
            if (banner != null) FormErrorBanner(banner),
            TextField(
              key: const Key('delete-password'),
              controller: _password,
              obscureText: true,
              autofocus: true,
              enabled: !_busy,
              decoration: InputDecoration(
                labelText: 'Password',
                errorText: serverFieldError(_error, 'password'),
              ),
              onSubmitted: (_) => _delete(),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: const Key('delete-confirm'),
          style: FilledButton.styleFrom(backgroundColor: error),
          onPressed: _busy ? null : _delete,
          child: _busy
              ? const SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Delete for good'),
        ),
      ],
    );
  }
}
