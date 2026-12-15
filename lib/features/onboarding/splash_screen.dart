import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/session.dart';
import '../../core/widgets/ui.dart';

/// Brand splash shown while the session is restored. Shows a retry button if
/// restoration fails (e.g. the store connection timed out).
class SplashScreen extends ConsumerWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final status = ref.watch(sessionProvider.select((s) => s.status));
    final failed = status == SessionStatus.error;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: c.brandSurface,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(Space.x24),
            child: Column(
              children: [
                const Spacer(flex: 3),
                const BrandEmblem(size: 210),
                const SizedBox(height: Space.x16),
                Text(
                  'onboarding.tagline'.tr(),
                  textAlign: TextAlign.center,
                  style: context.text.body.copyWith(
                    color: Colors.white.withValues(alpha: 0.8),
                  ),
                ),
                const Spacer(flex: 3),
                if (failed) ...[
                  Text(
                    'common.session_error'.tr(),
                    textAlign: TextAlign.center,
                    style: context.text.small.copyWith(color: Colors.white),
                  ),
                  const SizedBox(height: Space.x12),
                  AppButton.outline(
                    label: 'common.retry'.tr(),
                    expand: false,
                    onPressed: () => ref.read(sessionProvider.notifier).refresh(),
                  ),
                ] else
                  const SizedBox.square(
                    dimension: 24,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.4,
                      color: Colors.white,
                    ),
                  ),
                const SizedBox(height: Space.x24),
                Text(
                  'common.disclaimer'.tr(),
                  textAlign: TextAlign.center,
                  style: context.text.caption.copyWith(
                    color: Colors.white.withValues(alpha: 0.6),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
