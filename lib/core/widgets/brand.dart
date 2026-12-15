import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../data/models/access_tier.dart';
import '../theme/theme_context.dart';
import '../theme/tokens.dart';
import 'buttons.dart';
import 'feedback.dart';

/// Compact app mark (tile + tricolor shield). Exported from Figma
/// "Logo/Mark". Use for sizes up to ~96 px.
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 40});
  final double size;

  @override
  Widget build(BuildContext context) => SvgPicture.asset(
    'assets/brand/mark.svg',
    width: size,
    height: size,
    semanticsLabel: 'PrepCivic',
  );
}

/// Full emblem (shield, wreath, ribbon). Exported from Figma "Logo/Emblem".
class BrandEmblem extends StatelessWidget {
  const BrandEmblem({super.key, this.size = 200});
  final double size;

  @override
  Widget build(BuildContext context) => Image.asset(
    'assets/brand/emblem.png',
    width: size,
    height: size,
    semanticLabel: 'PrepCivic',
    filterQuality: FilterQuality.medium,
  );
}

/// Mark + "PrepCivic" wordmark.
class BrandLockup extends StatelessWidget {
  const BrandLockup({super.key, this.markSize = 40, this.onBrand = false});
  final double markSize;
  final bool onBrand;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final style = context.text.h2;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        BrandMark(size: markSize),
        const SizedBox(width: Space.x12),
        Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: 'Prep',
                style: style.copyWith(
                  color: onBrand ? Colors.white : c.textPrimary,
                ),
              ),
              TextSpan(
                text: 'Civic',
                style: style.copyWith(
                  color: onBrand ? c.goldSoft : c.primary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Illustration for a paid tier ("Tier Art" in Figma).
class TierArt extends StatelessWidget {
  const TierArt({super.key, required this.tier, this.size = 48});
  final AccessTier tier;
  final double size;

  static String asset(AccessTier tier) => switch (tier) {
    AccessTier.multiYear => 'assets/brand/tier_2_4_years.svg',
    AccessTier.tenYear => 'assets/brand/tier_10_years.svg',
    _ => 'assets/brand/tier_nationality.svg',
  };

  @override
  Widget build(BuildContext context) => SvgPicture.asset(
    asset(tier),
    width: size,
    height: size,
    excludeFromSemantics: true,
  );
}

/// Compact plan row for the paywall list ("Plan Card").
class PlanCard extends StatelessWidget {
  const PlanCard({
    super.key,
    required this.tier,
    required this.title,
    required this.subtitle,
    required this.price,
    required this.period,
    required this.selected,
    required this.onTap,
    this.badge,
    this.enabled = true,
  });

  final AccessTier tier;
  final String title;
  final String subtitle;
  final String price;
  final String period;
  final bool selected;
  final VoidCallback onTap;
  final String? badge;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    return Opacity(
      opacity: enabled ? 1 : 0.5,
      child: Semantics(
        selected: selected,
        inMutuallyExclusiveGroup: true,
        button: true,
        child: AnimatedContainer(
          duration: Motion.fast,
          decoration: BoxDecoration(
            color: selected ? c.primarySoft : c.surface,
            borderRadius: Radii.all(18),
            border: Border.all(
              color: selected ? c.primary : c.border,
              width: selected ? 2 : 1,
            ),
          ),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              borderRadius: Radii.all(18),
              onTap: enabled ? onTap : null,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    _Radio(selected: selected),
                    const SizedBox(width: Space.x12),
                    TierArt(tier: tier, size: 44),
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
                        ],
                      ),
                    ),
                    const SizedBox(width: Space.x8),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(price, style: t.h2.copyWith(color: c.textPrimary)),
                        Text(
                          period,
                          style: t.caption.copyWith(color: c.textSecondary),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Radio extends StatelessWidget {
  const _Radio({required this.selected});
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return AnimatedContainer(
      duration: Motion.fast,
      width: 24,
      height: 24,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: selected ? c.primary : Colors.transparent,
        border: selected ? null : Border.all(color: c.borderStrong, width: 2),
      ),
      child: selected
          ? Icon(Icons.check_rounded, size: 16, color: c.onBrand)
          : null,
    );
  }
}

/// Large plan card for the paywall carousel ("Tier Card").
class TierCard extends StatelessWidget {
  const TierCard({
    super.key,
    required this.tier,
    required this.title,
    required this.subtitle,
    required this.price,
    required this.period,
    required this.features,
    required this.ctaLabel,
    required this.onSelect,
    this.popularLabel,
    this.loading = false,
  });

  final AccessTier tier;
  final String title;
  final String subtitle;
  final String price;
  final String period;
  final List<String> features;
  final String ctaLabel;
  final VoidCallback? onSelect;
  final String? popularLabel;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    final (Color soft, Color tone) = switch (tier) {
      AccessTier.multiYear => (c.primarySoft, c.primary),
      AccessTier.tenYear => (c.goldSoft, c.gold),
      _ => (c.accentSoft, c.accent),
    };
    final popular = popularLabel != null;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: Radii.all(28),
        border: Border.all(
          color: popular ? c.gold : c.border,
          width: popular ? 2 : 1,
        ),
        boxShadow: Elevations.raised,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            color: soft,
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
            child: Column(
              children: [
                if (popular) ...[
                  AppBadge(popularLabel!, tone: BadgeTone.premium),
                  const SizedBox(height: Space.x8),
                ],
                TierArt(tier: tier, size: 128),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: t.h3),
                Text(subtitle, style: t.small.copyWith(color: c.textSecondary)),
                const SizedBox(height: Space.x12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(price, style: t.display.copyWith(color: tone)),
                    const SizedBox(width: 6),
                    Text(
                      period,
                      style: t.small.copyWith(color: c.textSecondary),
                    ),
                  ],
                ),
                const Divider(height: 24),
                for (final f in features) ...[
                  Row(
                    children: [
                      Icon(Icons.check_rounded, size: 18, color: c.success),
                      const SizedBox(width: 10),
                      Expanded(child: Text(f, style: t.small)),
                    ],
                  ),
                  const SizedBox(height: 10),
                ],
                const SizedBox(height: 6),
                AppButton(
                  label: ctaLabel,
                  onPressed: onSelect,
                  loading: loading,
                  variant: switch (tier) {
                    AccessTier.tenYear => AppButtonVariant.premium,
                    AccessTier.multiYear => AppButtonVariant.secondary,
                    _ => AppButtonVariant.primary,
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
