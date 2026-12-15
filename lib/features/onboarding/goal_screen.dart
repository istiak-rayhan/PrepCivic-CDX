import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/routes.dart';
import '../../app/settings.dart';
import '../../core/widgets/ui.dart';
import '../../data/models/access_tier.dart';
import '../../data/models/topic.dart';

/// First-launch step 3: what the learner is preparing for and (optionally)
/// when. Personalises copy and the recommended plan; it never grants access.
class GoalScreen extends ConsumerStatefulWidget {
  const GoalScreen({super.key});

  @override
  ConsumerState<GoalScreen> createState() => _GoalScreenState();
}

class _GoalScreenState extends ConsumerState<GoalScreen> {
  late ExamGoal? _goal = ref.read(settingsProvider).goal;
  late DateTime? _date = ref.read(settingsProvider).examDate;

  static const _options = [
    (ExamGoal.multiYear, AccessTier.multiYear),
    (ExamGoal.tenYear, AccessTier.tenYear),
    (ExamGoal.nationality, AccessTier.nationality),
    (ExamGoal.exploring, null),
  ];

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date ?? now.add(const Duration(days: 90)),
      firstDate: now,
      lastDate: now.add(const Duration(days: 730)),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _finish({bool save = true}) async {
    final settings = ref.read(settingsProvider.notifier);
    if (save) {
      if (_goal != null) await settings.setGoal(_goal!);
      await settings.setExamDate(_date);
    }
    await settings.completeOnboarding();
    if (mounted) context.go(Routes.authHub);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Scaffold(
      appBar: const AppTopBar(),
      body: Column(
        children: [
          Expanded(
            child: PageBody(
              spacing: Space.x12,
              children: [
                Text(
                  'onboarding.goal.step'.tr().toUpperCase(),
                  style: context.text.overline.copyWith(color: c.primary),
                ),
                Text('onboarding.goal.title'.tr(), style: context.text.h1),
                Text(
                  'onboarding.goal.subtitle'.tr(),
                  style: context.text.body.copyWith(color: c.textSecondary),
                ),
                const SizedBox(height: Space.x4),
                for (final (goal, tier) in _options)
                  SelectableOption(
                    title: 'onboarding.goal.${goal.id}.title'.tr(),
                    subtitle: 'onboarding.goal.${goal.id}.subtitle'.tr(),
                    leading: tier == null
                        ? null
                        : TierArt(tier: tier, size: 44),
                    code: tier == null ? '?' : null,
                    selected: _goal == goal,
                    onTap: () => setState(() => _goal = goal),
                  ),
                const SizedBox(height: Space.x4),
                AppTextField(
                  label: 'onboarding.goal.date_label'.tr(),
                  hint: 'onboarding.goal.date_hint'.tr(),
                  icon: Icons.event_outlined,
                  readOnly: true,
                  onTap: _pickDate,
                  controller: TextEditingController(
                    text: _date == null
                        ? ''
                        : DateFormat.yMMMMd(context.locale.toString())
                              .format(_date!),
                  ),
                ),
              ],
            ),
          ),
          BottomActions(
            children: [
              AppButton(
                label: 'common.continue'.tr(),
                onPressed: _goal == null ? null : _finish,
              ),
              AppButton.ghost(
                label: 'common.skip_for_now'.tr(),
                onPressed: () => _finish(save: false),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
