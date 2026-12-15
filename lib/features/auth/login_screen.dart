import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../app/routes.dart';
import '../../core/widgets/ui.dart';
import '../../data/repositories/auth_repository.dart';

/// Email + password login. Unverified accounts are routed to the
/// verify-email screen by the router instead of being signed out.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (_email.text.trim().isEmpty || _password.text.isEmpty) {
      setState(() => _error = 'auth.errors.fill_all'.tr());
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await ref.read(authRepositoryProvider).signIn(_email.text, _password.text);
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
      body: AutofillGroup(
        child: PageBody(
          children: [
            Text('auth.login.title'.tr(), style: context.text.h1),
            Text(
              'auth.login.subtitle'.tr(),
              style: context.text.body.copyWith(color: c.textSecondary),
            ),
            AppTextField(
              label: 'auth.fields.email'.tr(),
              controller: _email,
              icon: Icons.mail_outline_rounded,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.email],
            ),
            AppTextField(
              label: 'auth.fields.password'.tr(),
              controller: _password,
              icon: Icons.lock_outline_rounded,
              obscure: true,
              errorText: _error,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.password],
              onSubmitted: (_) => _submit(),
            ),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: LinkText(
                'auth.login.forgot'.tr(),
                onTap: () => context.push(Routes.forgot, extra: _email.text),
              ),
            ),
            AppButton(
              label: 'auth.login.cta'.tr(),
              loading: _loading,
              onPressed: _submit,
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'auth.login.no_account'.tr(),
                  style: context.text.small.copyWith(color: c.textSecondary),
                ),
                LinkText(
                  'auth.create_account'.tr(),
                  onTap: () => context.pushReplacement(Routes.signUp),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
