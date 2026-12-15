import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../core/widgets/ui.dart';

/// Avatar, greeting, exam countdown, streak pill and settings button.
class HomeHeader extends StatelessWidget {
  const HomeHeader({
    super.key,
    required this.initials,
    required this.firstName,
    required this.daysToExam,
    required this.streakDays,
    required this.onSettings,
  });

  /// Null shows a person icon (guests, accounts without a name or email).
  final String? initials;
  final String? firstName;
  final int? daysToExam;
  final int streakDays;
  final VoidCallback onSettings;

  String _subtitle() {
    final d = daysToExam;
    if (d == null || d < 0) return 'home.motivation'.tr();
    if (d == 0) return 'home.exam_today'.tr();
    if (d == 1) return 'home.exam_tomorrow'.tr();
    return 'home.exam_in_days'.tr(namedArgs: {'n': '$d'});
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    final name = firstName;
    return Row(
      children: [
        ExcludeSemantics(
          child: Container(
            width: 48,
            height: 48,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: c.primarySoft,
              shape: BoxShape.circle,
            ),
            child: initials == null
                ? Icon(Icons.person_rounded, color: c.primary, size: 26)
                : Text(
                    initials!,
                    maxLines: 1,
                    textScaler: TextScaler.noScaling,
                    style: t.bodyStrong.copyWith(color: c.primary),
                  ),
          ),
        ),
        const SizedBox(width: Space.x12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name == null
                    ? 'home.greeting'.tr()
                    : 'home.greeting_named'.tr(namedArgs: {'name': name}),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: t.h3,
              ),
              Text(
                _subtitle(),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: t.small.copyWith(color: c.textSecondary),
              ),
            ],
          ),
        ),
        const SizedBox(width: Space.x8),
        Semantics(
          label: 'home.streak_label'.tr(namedArgs: {'n': '$streakDays'}),
          excludeSemantics: true,
          child: Container(
            constraints: const BoxConstraints(minHeight: 36),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: c.warningSoft,
              borderRadius: Radii.all(Radii.full),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.local_fire_department_rounded,
                  size: 18,
                  color: c.warning,
                ),
                const SizedBox(width: 4),
                Text('$streakDays', style: t.bodyStrong),
              ],
            ),
          ),
        ),
        const SizedBox(width: Space.x8),
        AppIconButton(
          icon: Icons.notifications_none_rounded,
          tooltip: 'home.settings_tooltip'.tr(),
          onPressed: onSettings,
        ),
      ],
    );
  }
}
