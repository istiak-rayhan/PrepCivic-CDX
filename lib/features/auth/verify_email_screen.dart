import 'dart:async';
import 'dart:io' show Platform;

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/providers.dart';
import '../../app/session.dart';
import '../../core/widgets/ui.dart';
import '../../data/repositories/auth_repository.dart';

/// Shown while the signed-in account's email is unverified. Polls every few
/// seconds so tapping the link in the email continues automatically.
class VerifyEmailScreen extends ConsumerStatefulWidget {
  const VerifyEmailScreen({super.key});

  @override
  ConsumerState<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends ConsumerState<VerifyEmailScreen>
    with WidgetsBindingObserver {
  Timer? _poll;
  Timer? _cooldownTimer;
  int _cooldown = 60;
  bool _checking = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _startCooldown();
    _poll = Timer.periodic(const Duration(seconds: 5), (_) => _check(quiet: true));
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Returning from the mail app is the most likely moment of verification.
    if (state == AppLifecycleState.resumed) _check(quiet: true);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _poll?.cancel();
    _cooldownTimer?.cancel();
    super.dispose();
  }

  void _startCooldown() {
    _cooldownTimer?.cancel();
    setState(() => _cooldown = 60);
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_cooldown <= 1) t.cancel();
      if (mounted) setState(() => _cooldown--);
    });
  }

  Future<void> _check({bool quiet = false}) async {
    if (_checking) return;
    _checking = true;
    try {
      final verified = await ref.read(authRepositoryProvider).reloadVerified();
      if (verified) {
        await ref.read(sessionProvider.notifier).refresh();
      } else if (!quiet && mounted) {
        showToast(context, 'auth.verify.not_yet'.tr());
      }
    } catch (_) {
      if (!quiet && mounted) showToast(context, 'auth.errors.network'.tr(), error: true);
    } finally {
      _checking = false;
    }
  }

  Future<void> _resend() async {
    try {
      await ref.read(authRepositoryProvider).resendVerification();
      _startCooldown();
      if (mounted) showToast(context, 'auth.verify.resent'.tr());
    } on AuthFailure catch (e) {
      if (mounted) showToast(context, 'auth.errors.${e.code}'.tr(), error: true);
    }
  }

  Future<void> _openMail() async {
    final uri = Uri.parse(Platform.isIOS ? 'message://' : 'mailto:');
    if (!await launchUrl(uri) && mounted) {
      showToast(context, 'auth.verify.no_mail_app'.tr());
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final email = ref.watch(sessionProvider.select((s) => s.identity?.email)) ?? '';
    return Scaffold(
      appBar: AppTopBar(
        backIcon: Icons.close_rounded,
        onBack: () => ref.read(authRepositoryProvider).signOut(),
      ),
      body: Column(
        children: [
          Expanded(
            child: PageBody(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
              children: [
                Center(
                  child: Container(
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                      color: c.primarySoft.withValues(alpha: 0.6),
                      shape: BoxShape.circle,
                    ),
                    child: const Center(
                      child: IconTile(
                        icon: Icons.mark_email_unread_outlined,
                        size: 84,
                      ),
                    ),
                  ),
                ),
                Text(
                  'auth.verify.title'.tr(),
                  textAlign: TextAlign.center,
                  style: context.text.h1,
                ),
                Text(
                  'auth.verify.body'.tr(namedArgs: {'email': email}),
                  textAlign: TextAlign.center,
                  style: context.text.body.copyWith(color: c.textSecondary),
                ),
                InfoBanner(
                  tone: BadgeTone.warning,
                  message: 'auth.verify.spam_tip'.tr(),
                ),
              ],
            ),
          ),
          BottomActions(
            children: [
              AppButton(
                label: 'auth.verify.open_mail'.tr(),
                onPressed: _openMail,
              ),
              AppButton.secondary(
                label: 'auth.verify.done'.tr(),
                onPressed: () => _check(),
              ),
              LinkText(
                _cooldown > 0
                    ? 'auth.verify.resend_in'.tr(namedArgs: {'s': '$_cooldown'})
                    : 'auth.verify.resend'.tr(),
                onTap: _cooldown > 0 ? null : _resend,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
