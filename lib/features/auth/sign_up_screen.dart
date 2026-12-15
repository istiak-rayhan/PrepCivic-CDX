import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../app/routes.dart';
import '../../app/session.dart';
import '../../app/settings.dart';
import '../../core/widgets/ui.dart';
import '../../data/repositories/auth_repository.dart';
import 'legal_text.dart';

/// Create an account. On success the user is signed in but unverified, so
/// the router moves to the verify-email screen automatically.
class SignUpScreen extends ConsumerStatefulWidget {
  const SignUpScreen({super.key});

  @override
  ConsumerState<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends ConsumerState<SignUpScreen> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _agreed = false;
  bool _loading = false;
  String? _nameError;
  String? _emailError;
  String? _passwordError;
  String? _formError;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  static final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  bool _validate() {
    setState(() {
      _nameError = _name.text.trim().length < 2
          ? 'auth.errors.name_required'.tr()
          : null;
      _emailError = _emailPattern.hasMatch(_email.text.trim())
          ? null
          : 'auth.errors.invalid_email'.tr();
      _passwordError = PasswordStrength.score(_password.text) < 3
          ? 'auth.errors.weak_password'.tr()
          : null;
      _formError = _agreed ? null : 'auth.errors.accept_terms'.tr();
    });
    return _nameError == null &&
        _emailError == null &&
        _passwordError == null &&
        _formError == null;
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_validate()) return;
    setState(() => _loading = true);
    final settings = ref.read(settingsProvider);
    try {
      await ref
          .read(authRepositoryProvider)
          .signUp(
            name: _name.text,
            email: _email.text,
            password: _password.text,
            goal: settings.goal?.id,
            examDate: settings.examDate,
          );
    } on AuthFailure catch (e) {
      if (!mounted) return;
      setState(() {
        if (e.code == 'email_in_use' || e.code == 'invalid_email') {
          _emailError = 'auth.errors.${e.code}'.tr();
        } else if (e.code == 'weak_password') {
          _passwordError = 'auth.errors.weak_password'.tr();
        } else {
          _formError = 'auth.errors.${e.code}'.tr();
        }
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final isGuest = ref.watch(sessionProvider.select((s) => s.isGuest));
    return Scaffold(
      appBar: AppTopBar(title: 'auth.sign_up.title'.tr()),
      body: AutofillGroup(
        child: PageBody(
          children: [
            if (isGuest)
              InfoBanner(
                icon: Icons.auto_awesome_outlined,
                message: 'auth.sign_up.guest_banner'.tr(),
              ),
            AppTextField(
              label: 'auth.fields.name'.tr(),
              controller: _name,
              icon: Icons.person_outline_rounded,
              errorText: _nameError,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.name],
            ),
            AppTextField(
              label: 'auth.fields.email'.tr(),
              controller: _email,
              icon: Icons.mail_outline_rounded,
              errorText: _emailError,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.email],
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppTextField(
                  label: 'auth.fields.password'.tr(),
                  controller: _password,
                  icon: Icons.lock_outline_rounded,
                  obscure: true,
                  errorText: _passwordError,
                  textInputAction: TextInputAction.done,
                  autofillHints: const [AutofillHints.newPassword],
                  onChanged: (_) => setState(() {}),
                  onSubmitted: (_) => _submit(),
                ),
                const SizedBox(height: Space.x8),
                PasswordStrength(
                  password: _password.text,
                  label: (s) => 'auth.strength.$s'.tr(),
                ),
              ],
            ),
            AppCheckbox(
              value: _agreed,
              onChanged: (v) => setState(() => _agreed = v),
              label: const LegalText(prefixKey: 'auth.agree_prefix'),
            ),
            if (_formError != null)
              InfoBanner(message: _formError!, tone: BadgeTone.error),
            AppButton(
              label: 'auth.sign_up.cta'.tr(),
              loading: _loading,
              onPressed: _submit,
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'auth.have_account'.tr(),
                  style: context.text.small.copyWith(color: c.textSecondary),
                ),
                LinkText(
                  'auth.log_in'.tr(),
                  onTap: () => context.pushReplacement(Routes.login),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
