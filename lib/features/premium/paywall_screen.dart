import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/config.dart';
import '../../app/routes.dart';
import '../../core/widgets/ui.dart';
import '../settings/external_links.dart';
import 'paywall_controller.dart';
import 'purchase_flow.dart';
import 'widgets/plan_list.dart';

/// Figma P02 – list paywall. Plans come from RevenueCat; nothing here is
/// purchasable until the matching package has loaded.
class PaywallScreen extends ConsumerWidget {
  const PaywallScreen({super.key});

  static const purchaseButtonKey = Key('paywall.purchase');
  static const restoreButtonKey = Key('paywall.restore');

  static const _benefits = [
    (Icons.menu_book_outlined, 'premium.benefits.questions'),
    (Icons.timer_outlined, 'premium.benefits.mocks'),
    (Icons.all_inclusive_rounded, 'premium.benefits.lifetime'),
    (Icons.devices_outlined, 'premium.benefits.restore'),
  ];

  void _close(BuildContext context, [bool? result]) {
    if (context.canPop()) {
      context.pop(result);
    } else {
      context.go(Routes.home);
    }
  }

  Future<void> _purchase(BuildContext context, WidgetRef ref) async {
    final outcome = await ref.read(paywallProvider.notifier).purchase();
    if (!context.mounted) return;
    if (outcome == PurchaseOutcome.success) {
      context.pushReplacement(Routes.purchaseSuccess);
      return;
    }
    final key = outcome.messageKey;
    if (key != null) showToast(context, key.tr(), error: true);
  }

  Future<void> _restore(BuildContext context, WidgetRef ref) async {
    final result = await ref.read(paywallProvider.notifier).restore();
    if (!context.mounted) return;
    final restored = result.outcome == RestoreOutcome.restored;
    showToast(context, result.messageKey.tr(), error: !restored);
    if (restored) _close(context, true);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(paywallProvider);
    final controller = ref.read(paywallProvider.notifier);
    final c = context.colors;
    final t = context.text;
    final price = state.selectedPackage?.storeProduct.priceString;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 8, 0),
              child: Row(
                children: [
                  AppIconButton(
                    icon: Icons.close_rounded,
                    tooltip: 'premium.close'.tr(),
                    onPressed: state.busy ? null : () => _close(context, false),
                  ),
                  const Spacer(),
                  TextButton(
                    key: restoreButtonKey,
                    onPressed: state.busy ? null : () => _restore(context, ref),
                    style: TextButton.styleFrom(
                      minimumSize: const Size(44, 44),
                      foregroundColor: c.primary,
                    ),
                    child: Text(
                      'premium.restore'.tr(),
                      style: t.bodyStrong.copyWith(
                        color: state.busy ? c.textTertiary : c.primary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                children: [
                  Center(
                    child: IconTile(
                      icon: Icons.workspace_premium_rounded,
                      size: 56,
                      color: c.gold,
                      background: c.goldSoft,
                    ),
                  ),
                  const SizedBox(height: Space.x12),
                  Text(
                    'premium.title'.tr(),
                    textAlign: TextAlign.center,
                    style: t.h1,
                  ),
                  const SizedBox(height: Space.x4),
                  Text(
                    'premium.subtitle'.tr(),
                    textAlign: TextAlign.center,
                    style: t.body.copyWith(color: c.textSecondary),
                  ),
                  const SizedBox(height: Space.x16),
                  AppCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 6,
                    ),
                    child: Column(
                      children: [
                        for (final (icon, key) in _benefits)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            child: Row(
                              children: [
                                Icon(icon, size: 20, color: c.primary),
                                const SizedBox(width: Space.x12),
                                Expanded(
                                  child: Text(
                                    key.tr(),
                                    style: t.small.copyWith(
                                      color: c.textPrimary,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: Space.x8),
                                Icon(
                                  Icons.check_rounded,
                                  size: 20,
                                  color: c.success,
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: Space.x16),
                  if (state.issue != null) ...[
                    InfoBanner(
                      tone: state.issue == PaywallIssue.unavailable
                          ? BadgeTone.warning
                          : BadgeTone.error,
                      icon: state.issue == PaywallIssue.billingNotAllowed
                          ? Icons.storefront_outlined
                          : null,
                      message: state.issue!.messageKey.tr(),
                    ),
                    const SizedBox(height: Space.x8),
                    AppButton.secondary(
                      label: 'common.retry'.tr(),
                      icon: Icons.refresh_rounded,
                      onPressed: state.loading || state.busy
                          ? null
                          : controller.load,
                    ),
                    const SizedBox(height: Space.x16),
                  ],
                  if (state.loading)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: Space.x24),
                      child: LoadingView(message: 'premium.loading'.tr()),
                    )
                  else ...[
                    PlanList(
                      packages: state.packages,
                      selected: state.selected,
                      enabled: !state.busy,
                      onSelect: controller.select,
                    ),
                    const SizedBox(height: Space.x12),
                    Text(
                      'premium.same_content'.tr(),
                      textAlign: TextAlign.center,
                      style: t.caption.copyWith(color: c.textSecondary),
                    ),
                  ],
                ],
              ),
            ),
            BottomActions(
              children: [
                AppButton.premium(
                  key: purchaseButtonKey,
                  label: price == null
                      ? 'premium.unlock'.tr()
                      : 'premium.unlock_for'.tr(namedArgs: {'price': price}),
                  loading: state.busy,
                  onPressed: state.canPurchase
                      ? () => _purchase(context, ref)
                      : null,
                ),
                _LegalLine(enabled: !state.busy),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// "One-time payment…" with Terms · Privacy links.
class _LegalLine extends StatelessWidget {
  const _LegalLine({required this.enabled});
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final style = context.text.caption.copyWith(color: c.textTertiary);
    final link = context.text.caption.copyWith(
      color: c.primary,
      fontWeight: FontWeight.w700,
      decoration: TextDecoration.underline,
      decorationColor: c.primary,
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('premium.legal'.tr(), textAlign: TextAlign.center, style: style),
        Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            _Link(
              label: 'premium.terms'.tr(),
              style: link,
              onTap: enabled
                  ? () => openExternalUrl(context, AppConfig.termsUrl)
                  : null,
            ),
            Text('·', style: style),
            _Link(
              label: 'premium.privacy'.tr(),
              style: link,
              onTap: enabled
                  ? () => openExternalUrl(context, AppConfig.privacyUrl)
                  : null,
            ),
          ],
        ),
      ],
    );
  }
}

/// Text link with a 44 px minimum touch target.
class _Link extends StatelessWidget {
  const _Link({required this.label, required this.style, this.onTap});
  final String label;
  final TextStyle style;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    link: true,
    child: InkWell(
      onTap: onTap,
      borderRadius: Radii.all(Radii.sm),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44, minWidth: 44),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: Space.x8),
          child: Center(widthFactor: 1, child: Text(label, style: style)),
        ),
      ),
    ),
  );
}
