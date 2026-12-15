import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

import '../../../core/widgets/ui.dart';
import '../../../data/models/access_tier.dart';
import '../purchase_flow.dart';

/// The three paid plans as [PlanCard]s. A plan whose package did not load is
/// shown disabled with no price. On narrow screens or large text sizes the
/// price moves under the title so nothing is squeezed or clipped.
class PlanList extends StatelessWidget {
  const PlanList({
    super.key,
    required this.packages,
    required this.selected,
    required this.onSelect,
    this.enabled = true,
  });

  final Map<AccessTier, Package> packages;
  final AccessTier selected;
  final ValueChanged<AccessTier> onSelect;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context).scale(1);
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth / scale < 330;
        return Column(
          children: [
            for (final tier in AccessTier.paid) ...[
              _plan(context, tier, compact),
              if (tier != AccessTier.paid.last)
                const SizedBox(height: Space.x12),
            ],
          ],
        );
      },
    );
  }

  Widget _plan(BuildContext context, AccessTier tier, bool compact) {
    final package = packages[tier];
    final available = package != null;
    final title = planTitle(tier);
    final subtitle = 'premium.plans.${planKey(tier)}.subtitle'.tr();
    final price = package?.storeProduct.priceString ?? '—';
    final period = available
        ? 'premium.one_time'.tr()
        : 'premium.unavailable'.tr();
    final badge = tier == AccessTier.tenYear ? 'premium.popular'.tr() : null;
    final isSelected = available && selected == tier;
    final canTap = enabled && available;
    if (!compact) {
      return PlanCard(
        tier: tier,
        title: title,
        subtitle: subtitle,
        price: price,
        period: period,
        badge: badge,
        selected: isSelected,
        enabled: canTap,
        onTap: () => onSelect(tier),
      );
    }
    return _CompactPlanCard(
      tier: tier,
      title: title,
      subtitle: subtitle,
      price: price,
      period: period,
      badge: badge,
      selected: isSelected,
      enabled: canTap,
      onTap: () => onSelect(tier),
    );
  }
}

/// Stacked variant of [PlanCard] for narrow / enlarged-text layouts.
class _CompactPlanCard extends StatelessWidget {
  const _CompactPlanCard({
    required this.tier,
    required this.title,
    required this.subtitle,
    required this.price,
    required this.period,
    required this.selected,
    required this.enabled,
    required this.onTap,
    this.badge,
  });

  final AccessTier tier;
  final String title;
  final String subtitle;
  final String price;
  final String period;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;
  final String? badge;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    return Opacity(
      opacity: enabled || selected ? 1 : 0.5,
      child: Semantics(
        selected: selected,
        inMutuallyExclusiveGroup: true,
        button: true,
        child: Material(
          color: selected ? c.primarySoft : c.surface,
          shape: RoundedRectangleBorder(
            borderRadius: Radii.all(18),
            side: BorderSide(
              color: selected ? c.primary : c.border,
              width: selected ? 2 : 1,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: enabled ? onTap : null,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    selected
                        ? Icons.check_circle_rounded
                        : Icons.radio_button_unchecked_rounded,
                    size: 24,
                    color: selected ? c.primary : c.borderStrong,
                  ),
                  const SizedBox(width: Space.x12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (badge != null) ...[
                          AppBadge(badge!, tone: BadgeTone.premium),
                          const SizedBox(height: 4),
                        ],
                        Text(
                          title,
                          style: t.bodyStrong.copyWith(color: c.textPrimary),
                        ),
                        Text(
                          subtitle,
                          style: t.caption.copyWith(color: c.textSecondary),
                        ),
                        const SizedBox(height: Space.x8),
                        Wrap(
                          crossAxisAlignment: WrapCrossAlignment.end,
                          spacing: 6,
                          children: [
                            Text(
                              price,
                              style: t.h3.copyWith(color: c.textPrimary),
                            ),
                            Text(
                              period,
                              style: t.caption.copyWith(color: c.textSecondary),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
