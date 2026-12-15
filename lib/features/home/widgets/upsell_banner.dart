import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../core/widgets/ui.dart';

/// Gold upsell shown to free users only.
class UpsellBanner extends StatelessWidget {
  const UpsellBanner({super.key, required this.questionCount, this.onTap});

  final int questionCount;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    return Semantics(
      button: true,
      child: AppCard(
        color: c.goldSoft,
        border: false,
        onTap: onTap,
        child: Row(
          children: [
            IconTile(
              icon: Icons.workspace_premium_rounded,
              color: c.gold,
              background: c.surface,
            ),
            const SizedBox(width: Space.x12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'home.upsell_title'.tr(
                      namedArgs: {'n': '$questionCount'},
                    ),
                    style: t.bodyStrong,
                  ),
                  Text(
                    'home.upsell_subtitle'.tr(),
                    style: t.small.copyWith(color: c.textSecondary),
                  ),
                ],
              ),
            ),
            const SizedBox(width: Space.x8),
            Icon(
              context.isRtl
                  ? Icons.chevron_left_rounded
                  : Icons.chevron_right_rounded,
              color: c.gold,
            ),
          ],
        ),
      ),
    );
  }
}
