import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/config.dart';
import '../../app/providers.dart';
import '../../app/routes.dart';
import '../../app/session.dart';
import '../../core/widgets/ui.dart';
import 'legal_text.dart';

/// Welcome / auth hub: create an account, log in, or continue as a guest.
class AuthHubScreen extends ConsumerStatefulWidget {
  const AuthHubScreen({super.key});

  @override
  ConsumerState<AuthHubScreen> createState() => _AuthHubScreenState();
}

class _AuthHubScreenState extends ConsumerState<AuthHubScreen> {
  bool _guestLoading = false;

  Future<void> _continueAsGuest() async {
    setState(() => _guestLoading = true);
    try {
      await ref.read(authRepositoryProvider).continueAsGuest();
      await ref.read(sessionProvider.notifier).refresh();
    } finally {
      if (mounted) setState(() => _guestLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final isGuest = ref.watch(sessionProvider.select((s) => s.isGuest));
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: c.brandSurface,
        body: Column(
          children: [
            Expanded(
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      if (isGuest)
                        AppIconButton(
                          icon: Icons.close_rounded,
                          tooltip: 'common.close'.tr(),
                          tone: IconButtonTone.onBrand,
                          onPressed: () => context.go(Routes.profile),
                        ),
                      const Spacer(),
                      const BrandMark(size: 64),
                      const SizedBox(height: Space.x16),
                      Text(
                        'auth.hub.headline'.tr(),
                        style: context.text.h1.copyWith(color: Colors.white),
                      ),
                      const SizedBox(height: Space.x16),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final k in ['questions', 'themes', 'languages'])
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.14),
                                borderRadius: Radii.all(Radii.full),
                              ),
                              child: Text(
                                'auth.hub.proof_$k'.tr(),
                                style: context.text.caption.copyWith(
                                  color: Colors.white,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Container(
              decoration: BoxDecoration(
                color: c.surface,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(28),
                ),
              ),
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 28, 24, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text('auth.hub.title'.tr(), style: context.text.h2),
                      const SizedBox(height: 4),
                      Text(
                        'auth.hub.subtitle'.tr(),
                        style: context.text.body.copyWith(
                          color: c.textSecondary,
                        ),
                      ),
                      const SizedBox(height: Space.x16),
                      if (AppConfig.socialSignInEnabled) ...[
                        SocialButton(
                          provider: SocialProvider.apple,
                          label: 'auth.continue_apple'.tr(),
                          onPressed: null,
                        ),
                        const SizedBox(height: Space.x12),
                        SocialButton(
                          provider: SocialProvider.google,
                          label: 'auth.continue_google'.tr(),
                          onPressed: null,
                        ),
                        const SizedBox(height: Space.x12),
                      ],
                      AppButton(
                        label: 'auth.hub.continue_email'.tr(),
                        icon: Icons.mail_outline_rounded,
                        onPressed: () => context.push(Routes.signUp),
                      ),
                      if (!isGuest) ...[
                        const SizedBox(height: Space.x8),
                        AppButton.ghost(
                          label: 'auth.hub.guest'.tr(),
                          loading: _guestLoading,
                          onPressed: _continueAsGuest,
                        ),
                      ],
                      const SizedBox(height: Space.x8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            'auth.have_account'.tr(),
                            style: context.text.small.copyWith(
                              color: c.textSecondary,
                            ),
                          ),
                          LinkText(
                            'auth.log_in'.tr(),
                            onTap: () => context.push(Routes.login),
                          ),
                        ],
                      ),
                      const SizedBox(height: Space.x8),
                      const LegalText(),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
