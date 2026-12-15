import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/widgets/ui.dart';
import 'settings_providers.dart';

/// Figma R06. Resolves to true once the account has been deleted. The
/// password re-authenticates first, so a wrong password deletes nothing.
Future<bool> showDeleteAccountSheet(BuildContext context) async {
  final deleted = await showAppSheet<bool>(
    context,
    builder: (_) => const DeleteAccountSheet(),
  );
  return deleted ?? false;
}

class DeleteAccountSheet extends ConsumerStatefulWidget {
  const DeleteAccountSheet({super.key});

  @override
  ConsumerState<DeleteAccountSheet> createState() => _DeleteAccountSheetState();
}

class _DeleteAccountSheetState extends ConsumerState<DeleteAccountSheet> {
  final _password = TextEditingController();
  bool _busy = false;
  DeleteAccountError? _error;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _delete() async {
    final password = _password.text;
    if (password.isEmpty || _busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(accountDeleterProvider)(password);
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      debugPrint('Account deletion failed: $error');
      if (mounted) {
        setState(() {
          _busy = false;
          _error = DeleteAccountError.from(error);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return PopScope(
      canPop: !_busy,
      child: SingleChildScrollView(
        child: SheetContent(
          icon: Icons.delete_outline_rounded,
          iconColor: c.error,
          iconBackground: c.errorSoft,
          title: 'settings.delete.title'.tr(),
          message: 'settings.delete.message'.tr(),
          extra: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              InfoBanner(
                message: 'settings.delete.purchases_note'.tr(),
                tone: BadgeTone.primary,
              ),
              const SizedBox(height: Space.x16),
              AppTextField(
                label: 'settings.delete.password'.tr(),
                controller: _password,
                icon: Icons.lock_outline_rounded,
                obscure: true,
                enabled: !_busy,
                autofillHints: const [AutofillHints.password],
                textInputAction: TextInputAction.done,
                errorText: _error?.messageKey.tr(),
                onChanged: (_) => setState(() => _error = null),
                onSubmitted: (_) => _delete(),
              ),
            ],
          ),
          actions: [
            AppButton.danger(
              label: 'settings.delete.confirm'.tr(),
              loading: _busy,
              onPressed: _password.text.isEmpty ? null : _delete,
            ),
            AppButton.ghost(
              label: 'settings.delete.keep'.tr(),
              onPressed: _busy ? null : () => Navigator.pop(context, false),
            ),
          ],
        ),
      ),
    );
  }
}
