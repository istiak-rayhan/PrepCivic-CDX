import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../core/widgets/ui.dart';

/// Figma H08 – shown when a free learner asks for more practice.
/// Resolves to true when the learner wants to see the plans.
Future<bool> showFreeLimitSheet(BuildContext context) async {
  final result = await showAppSheet<bool>(
    context,
    builder: (sheetContext) => const _FreeLimitSheet(),
  );
  return result ?? false;
}

class _FreeLimitSheet extends StatelessWidget {
  const _FreeLimitSheet();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final benefits = [
      'practice.upsell.benefit_questions'.tr(),
      'practice.upsell.benefit_exams'.tr(),
      'practice.upsell.benefit_review'.tr(),
    ];
    return SingleChildScrollView(
      child: SheetContent(
        icon: Icons.workspace_premium_outlined,
        iconColor: c.gold,
        iconBackground: c.goldSoft,
        title: 'practice.upsell.title'.tr(),
        message: 'practice.upsell.message'.tr(),
        extra: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(Space.x16),
          decoration: BoxDecoration(
            color: c.surfaceAlt,
            borderRadius: Radii.all(Radii.md),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final b in benefits)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.check_rounded, size: 18, color: c.success),
                      const SizedBox(width: Space.x8),
                      Expanded(
                        child: Text(
                          b,
                          style: context.text.small.copyWith(
                            color: c.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        actions: [
          AppButton.premium(
            label: 'practice.upsell.cta'.tr(),
            onPressed: () => Navigator.pop(context, true),
          ),
          AppButton.ghost(
            label: 'practice.upsell.later'.tr(),
            onPressed: () => Navigator.pop(context, false),
          ),
        ],
      ),
    );
  }
}
