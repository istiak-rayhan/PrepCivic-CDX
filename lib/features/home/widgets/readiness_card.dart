import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../core/widgets/ui.dart';

// brandSurface stays deep blue in dark mode, so its foreground is always white
// (same convention as IconButtonTone.onBrand).
const _onHero = Colors.white;

/// Brand hero: exam readiness, score ring and today's goal.
class ReadinessCard extends StatelessWidget {
  const ReadinessCard({
    super.key,
    required this.readinessPercent,
    required this.targetPercent,
    required this.answeredToday,
    required this.dailyGoal,
    required this.onContinue,
  });

  final int readinessPercent;
  final int targetPercent;
  final int answeredToday;
  final int dailyGoal;
  final VoidCallback? onContinue;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    final gap = targetPercent - readinessPercent;
    final helper = gap > 0
        ? 'home.readiness_gap'.tr(
            namedArgs: {'target': '$targetPercent', 'n': '$gap'},
          )
        : 'home.readiness_ready'.tr();
    final goalDone = answeredToday >= dailyGoal;
    final narrow = MediaQuery.sizeOf(context).width < 360;

    return Container(
      padding: const EdgeInsets.all(Space.x20),
      decoration: BoxDecoration(
        color: c.brandSurface,
        borderRadius: Radii.all(Radii.xl),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'home.readiness_title'.tr().toUpperCase(),
                      style: t.overline.copyWith(
                        color: _onHero.withValues(alpha: 0.72),
                      ),
                    ),
                    const SizedBox(height: Space.x4),
                    Semantics(
                      label: 'home.readiness_semantics'.tr(
                        namedArgs: {'n': '$readinessPercent'},
                      ),
                      excludeSemantics: true,
                      child: Text(
                        'common.percent'.tr(
                          namedArgs: {'n': '$readinessPercent'},
                        ),
                        style: t.display.copyWith(color: _onHero),
                      ),
                    ),
                    const SizedBox(height: Space.x4),
                    Text(
                      helper,
                      style: t.small.copyWith(
                        color: _onHero.withValues(alpha: 0.85),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: Space.x12),
              ExcludeSemantics(
                child: ScoreRing(
                  value: readinessPercent / 100,
                  size: narrow ? 64 : 84,
                  stroke: narrow ? 9 : 12,
                  color: _onHero,
                  trackColor: _onHero.withValues(alpha: 0.2),
                ),
              ),
            ],
          ),
          const SizedBox(height: Space.x16),
          Container(
            padding: const EdgeInsetsDirectional.fromSTEB(14, 10, 10, 10),
            decoration: BoxDecoration(
              color: _onHero.withValues(alpha: 0.12),
              borderRadius: Radii.all(Radii.lg),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        goalDone
                            ? 'home.goal_done'.tr(
                                namedArgs: {'done': '$answeredToday'},
                              )
                            : 'home.goal_progress'.tr(
                                namedArgs: {
                                  'done': '$answeredToday',
                                  'goal': '$dailyGoal',
                                },
                              ),
                        style: t.small.copyWith(color: _onHero),
                      ),
                      const SizedBox(height: Space.x8),
                      AppProgressBar(
                        value: dailyGoal == 0 ? 1 : answeredToday / dailyGoal,
                        color: _onHero,
                        trackColor: _onHero.withValues(alpha: 0.24),
                        height: 6,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: Space.x12),
                _HeroButton(
                  label: 'home.continue'.tr(),
                  onPressed: onContinue,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroButton extends StatelessWidget {
  const _HeroButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      button: true,
      enabled: onPressed != null,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: _onHero,
        borderRadius: Radii.all(Radii.md),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44, minWidth: 44),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: Space.x16),
              child: Center(
                widthFactor: 1,
                child: Text(
                  label,
                  maxLines: 1,
                  style: context.text.bodyStrong.copyWith(
                    color: c.brandSurface,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
