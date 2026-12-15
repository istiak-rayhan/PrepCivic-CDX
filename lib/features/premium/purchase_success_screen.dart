import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/routes.dart';
import '../../app/session.dart';
import '../../core/widgets/ui.dart';
import 'purchase_flow.dart';

/// Figma P03 – shown (via pushReplacement) after a verified purchase. The
/// plan name comes from the session tier the paywall just applied.
class PurchaseSuccessScreen extends ConsumerWidget {
  const PurchaseSuccessScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tier = ref.watch(sessionProvider.select((s) => s.tier));
    final c = context.colors;
    final t = context.text;
    final plan = tier.isPaid ? planTitle(tier) : 'common.premium'.tr();
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) context.go(Routes.home);
      },
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(24, 32, 24, 16),
                    child: Column(
                      children: [
                        const _Celebration(),
                        const SizedBox(height: Space.x24),
                        Text(
                          'premium.success.title'.tr(),
                          textAlign: TextAlign.center,
                          style: t.h1,
                        ),
                        const SizedBox(height: Space.x8),
                        Text(
                          'premium.success.body'.tr(namedArgs: {'plan': plan}),
                          textAlign: TextAlign.center,
                          style: t.body.copyWith(color: c.textSecondary),
                        ),
                        const SizedBox(height: Space.x20),
                        AppCard(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.receipt_long_outlined,
                                size: 20,
                                color: c.textSecondary,
                              ),
                              const SizedBox(width: Space.x12),
                              Expanded(
                                child: Text(
                                  'premium.success.receipt'.tr(),
                                  style: t.small.copyWith(
                                    color: c.textSecondary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              BottomActions(
                children: [
                  AppButton(
                    label: 'premium.success.start_exam'.tr(),
                    icon: Icons.assignment_outlined,
                    onPressed: () => context.go(Routes.exam),
                  ),
                  AppButton.ghost(
                    label: 'premium.success.home'.tr(),
                    onPressed: () => context.go(Routes.home),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Gold crown medallion with a few confetti dots (decorative).
class _Celebration extends StatelessWidget {
  const _Celebration();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    Widget dot(Color color, double size) => Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
    return ExcludeSemantics(
      child: SizedBox(
        width: 220,
        height: 170,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: 140,
              height: 140,
              decoration: BoxDecoration(
                color: c.goldSoft,
                shape: BoxShape.circle,
              ),
            ),
            Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(color: c.gold, shape: BoxShape.circle),
              child: Icon(
                Icons.workspace_premium_rounded,
                size: 48,
                color: c.onBrand,
              ),
            ),
            PositionedDirectional(top: 6, start: 4, child: dot(c.accent, 10)),
            PositionedDirectional(top: 0, start: 120, child: dot(c.warning, 6)),
            PositionedDirectional(top: 30, end: 8, child: dot(c.primary, 12)),
            PositionedDirectional(bottom: 22, end: 22, child: dot(c.gold, 10)),
            PositionedDirectional(
              bottom: 6,
              start: 30,
              child: dot(c.success, 8),
            ),
          ],
        ),
      ),
    );
  }
}
