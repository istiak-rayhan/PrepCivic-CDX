import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../core/widgets/ui.dart';
import '../../data/repositories/auth_repository.dart';

/// Sends a password-reset link and confirms inline.
class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key, this.email});
  final String? email;

  @override
  ConsumerState<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  late final _email = TextEditingController(text: widget.email);
  bool _loading = false;
  bool _sent = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await ref.read(authRepositoryProvider).sendPasswordReset(_email.text);
      if (mounted) setState(() => _sent = true);
    } on AuthFailure catch (e) {
      if (mounted) setState(() => _error = 'auth.errors.${e.code}'.tr());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Scaffold(
      appBar: const AppTopBar(),
      body: PageBody(
        children: [
          const Align(
            alignment: AlignmentDirectional.centerStart,
            child: IconTile(icon: Icons.lock_reset_rounded, size: 56),
          ),
          Text('auth.forgot.title'.tr(), style: context.text.h1),
          Text(
            'auth.forgot.subtitle'.tr(),
            style: context.text.body.copyWith(color: c.textSecondary),
          ),
          AppTextField(
            label: 'auth.fields.email'.tr(),
            controller: _email,
            icon: Icons.mail_outline_rounded,
            keyboardType: TextInputType.emailAddress,
            errorText: _error,
            textInputAction: TextInputAction.send,
            onSubmitted: (_) => _send(),
          ),
          AppButton(
            label: 'auth.forgot.cta'.tr(),
            loading: _loading,
            onPressed: _send,
          ),
          if (_sent)
            InfoBanner(
              tone: BadgeTone.success,
              title: 'auth.forgot.sent_title'.tr(),
              message: 'auth.forgot.sent_body'.tr(
                namedArgs: {'email': _email.text.trim()},
              ),
            ),
          Center(
            child: LinkText('auth.forgot.back'.tr(), onTap: () => context.pop()),
          ),
        ],
      ),
    );
  }
}
