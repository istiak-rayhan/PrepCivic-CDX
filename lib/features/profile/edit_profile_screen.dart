import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../app/session.dart';
import '../../app/settings.dart';
import '../../core/widgets/ui.dart';
import '../../data/models/topic.dart';
import '../../data/repositories/profile_repository.dart';
import 'profile_providers.dart';
import 'profile_screen.dart';

/// Figma R04 – name, (read-only) email, exam goal and exam date.
class EditProfileScreen extends ConsumerStatefulWidget {
  const EditProfileScreen({super.key});

  static const saveButtonKey = Key('editProfile.save');

  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<EditProfileScreen> {
  late final TextEditingController _name;
  late final TextEditingController _email;
  final _date = TextEditingController();
  ExamGoal? _goal;
  DateTime? _examDate;
  bool _saving = false;
  bool _nameError = false;

  @override
  void initState() {
    super.initState();
    final profile = ref.read(profileProvider).value;
    final identity = ref.read(sessionProvider).identity;
    final settings = ref.read(settingsProvider);
    _name = TextEditingController(
      text: profile?.name ?? identity?.displayName ?? '',
    );
    _email = TextEditingController(text: profile?.email ?? identity?.email);
    _goal = settings.goal ?? ExamGoal.fromId(profile?.goal);
    _examDate = settings.examDate ?? profile?.examDate;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _date.text = _examDate == null ? '' : formatExamDate(context, _examDate!);
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _date.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await pickExamDate(context, _examDate);
    if (picked == null || !mounted) return;
    setState(() {
      _examDate = picked;
      _date.text = formatExamDate(context, picked);
    });
  }

  void _clearDate() => setState(() {
    _examDate = null;
    _date.clear();
  });

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _nameError = true);
      return;
    }
    setState(() => _saving = true);
    final settings = ref.read(settingsProvider.notifier);
    try {
      await ref
          .read(profileRepositoryProvider)
          .update(
            name: name,
            goal: _goal?.id,
            examDate: _examDate,
            clearExamDate: _examDate == null,
          );
      if (_goal != null) await settings.setGoal(_goal!);
      await settings.setExamDate(_examDate);
      ref.invalidate(profileProvider);
      if (!mounted) return;
      showToast(context, 'profile.edit_screen.saved'.tr());
      final popped = await Navigator.maybePop(context);
      if (!popped && mounted) setState(() => _saving = false);
    } catch (error) {
      debugPrint('Profile update failed: $error');
      if (!mounted) return;
      setState(() => _saving = false);
      showToast(context, 'profile.edit_screen.save_failed'.tr(), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final identity = ref.watch(sessionProvider.select((s) => s.identity));
    // Fill in the form if the profile finishes loading after opening.
    ref.listen(profileProvider, (_, next) {
      final profile = next.value;
      if (profile == null) return;
      setState(() {
        if (_name.text.isEmpty) _name.text = profile.name ?? '';
        if (_email.text.isEmpty) _email.text = profile.email ?? '';
      });
    });
    final c = context.colors;
    final t = context.text;
    return Scaffold(
      appBar: AppTopBar(title: 'profile.edit_screen.title'.tr()),
      body: Column(
        children: [
          Expanded(
            child: PageBody(
              children: [
                Center(
                  child: ValueListenableBuilder(
                    valueListenable: _name,
                    builder: (context, value, _) => ProfileAvatar(
                      initials: ProfileData(
                        name: value.text,
                        email: _email.text,
                      ).initials,
                      size: 88,
                    ),
                  ),
                ),
                AppTextField(
                  label: 'profile.edit_screen.name'.tr(),
                  controller: _name,
                  icon: Icons.person_outline_rounded,
                  enabled: !_saving,
                  textInputAction: TextInputAction.done,
                  autofillHints: const [AutofillHints.name],
                  errorText: _nameError
                      ? 'profile.edit_screen.name_error'.tr()
                      : null,
                  onChanged: (_) {
                    if (_nameError) setState(() => _nameError = false);
                  },
                ),
                if (_email.text.isNotEmpty)
                  AppTextField(
                    label: identity?.emailVerified ?? false
                        ? 'profile.edit_screen.email_verified'.tr()
                        : 'profile.edit_screen.email'.tr(),
                    controller: _email,
                    icon: Icons.mail_outline_rounded,
                    readOnly: true,
                    enabled: false,
                  ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'profile.edit_screen.goal'.tr(),
                      style: t.small.copyWith(color: c.textSecondary),
                    ),
                    const SizedBox(height: Space.x8),
                    Wrap(
                      spacing: Space.x8,
                      runSpacing: Space.x8,
                      children: [
                        for (final goal in ExamGoal.values)
                          AppChip(
                            label: 'profile.edit_screen.goals.${goal.id}'.tr(),
                            selected: _goal == goal,
                            onTap: _saving
                                ? null
                                : () => setState(() => _goal = goal),
                          ),
                      ],
                    ),
                  ],
                ),
                AppTextField(
                  label: 'profile.edit_screen.date'.tr(),
                  hint: 'profile.edit_screen.date_hint'.tr(),
                  controller: _date,
                  icon: Icons.event_outlined,
                  readOnly: true,
                  enabled: !_saving,
                  onTap: _pickDate,
                  trailing: _examDate == null
                      ? null
                      : IconButton(
                          tooltip: 'profile.edit_screen.clear_date'.tr(),
                          icon: Icon(
                            Icons.close_rounded,
                            color: c.textTertiary,
                          ),
                          onPressed: _saving ? null : _clearDate,
                        ),
                ),
              ],
            ),
          ),
          BottomActions(
            children: [
              AppButton(
                key: EditProfileScreen.saveButtonKey,
                label: 'profile.edit_screen.save'.tr(),
                loading: _saving,
                onPressed: _save,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
