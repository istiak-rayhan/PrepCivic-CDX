import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/config.dart';
import '../../app/routes.dart';
import '../../app/session.dart';
import '../../app/settings.dart';
import '../../core/l10n/languages.dart';
import '../../core/widgets/ui.dart';
import '../../data/repositories/profile_repository.dart';
import '../premium/purchase_flow.dart';
import '../settings/external_links.dart';
import 'profile_providers.dart';

/// Profile tab. Figma R01 for accounts, R07 for guests.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    final guest = session.isGuest || !session.isSignedIn;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: PageBody(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            Row(
              children: [
                Expanded(
                  child: Text('profile.title'.tr(), style: context.text.h1),
                ),
                AppIconButton(
                  icon: Icons.tune_rounded,
                  tooltip: 'profile.settings'.tr(),
                  onPressed: () => context.push(Routes.settings),
                ),
              ],
            ),
            if (guest) ...[
              const _GuestCard(),
              if (!session.isPremium) const _UpgradeCard(),
              AppListGroup(
                children: [
                  AppListRow(
                    icon: Icons.language_rounded,
                    label: 'profile.menu.app_language'.tr(),
                    trailing: ListRowTrailing.value,
                    value: AppLanguage.of(
                      context.locale.languageCode,
                    ).nativeName,
                    onTap: () => context.push(Routes.appLanguage),
                  ),
                  AppListRow(
                    icon: Icons.help_outline_rounded,
                    label: 'profile.menu.help'.tr(),
                    onTap: () => openSupportEmail(
                      context,
                      subject: 'settings.help_subject'.tr(),
                    ),
                  ),
                  AppListRow(
                    icon: Icons.shield_outlined,
                    label: 'profile.menu.privacy'.tr(),
                    onTap: () => openExternalUrl(context, AppConfig.privacyUrl),
                  ),
                ],
              ),
            ] else ...[
              const _AccountCard(),
              const _ExamCountdownCard(),
              const _InviteCard(),
              if (!session.isPremium) const _UpgradeCard(),
              AppListGroup(
                children: [
                  AppListRow(
                    icon: Icons.bookmark_border_rounded,
                    label: 'profile.menu.saved'.tr(),
                    description: 'profile.menu.saved_sub'.tr(),
                    onTap: () => context.push(Routes.saved),
                  ),
                  AppListRow(
                    icon: Icons.fact_check_outlined,
                    label: 'profile.menu.history'.tr(),
                    description: 'profile.menu.history_sub'.tr(),
                    onTap: () => context.go(Routes.progress),
                  ),
                  AppListRow(
                    icon: Icons.tune_rounded,
                    label: 'profile.settings'.tr(),
                    description: 'profile.menu.settings_sub'.tr(),
                    onTap: () => context.push(Routes.settings),
                  ),
                  AppListRow(
                    icon: Icons.help_outline_rounded,
                    label: 'profile.menu.help'.tr(),
                    onTap: () => openSupportEmail(
                      context,
                      subject: 'settings.help_subject'.tr(),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Avatar, name, email, plan badge and edit action.
class _AccountCard extends ConsumerWidget {
  const _AccountCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    final profile = ref.watch(profileProvider).value;
    final identity = session.identity;
    final c = context.colors;
    final t = context.text;
    final name =
        _nonEmpty(profile?.name) ??
        _nonEmpty(identity?.displayName) ??
        'profile.fallback_name'.tr();
    final email = _nonEmpty(profile?.email) ?? identity?.email;
    final initials = ProfileData(name: name, email: email).initials;

    return AppCard(
      child: Row(
        children: [
          ProfileAvatar(initials: initials, size: 64),
          const SizedBox(width: Space.x16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: t.h3),
                if (email != null)
                  Text(email, style: t.small.copyWith(color: c.textSecondary)),
                const SizedBox(height: Space.x8),
                AppBadge(
                  session.isPremium
                      ? 'profile.premium_badge'.tr(
                          namedArgs: {'plan': planTitle(session.tier)},
                        )
                      : 'profile.free_badge'.tr(),
                  tone: session.isPremium
                      ? BadgeTone.premium
                      : BadgeTone.primary,
                ),
              ],
            ),
          ),
          AppIconButton(
            icon: Icons.edit_outlined,
            tone: IconButtonTone.ghost,
            tooltip: 'profile.edit'.tr(),
            onPressed: () => context.push(Routes.editProfile),
          ),
        ],
      ),
    );
  }
}

String? _nonEmpty(String? value) =>
    value == null || value.trim().isEmpty ? null : value.trim();

/// Initials in a filled circle.
class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar({super.key, required this.initials, this.size = 64});
  final String initials;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: c.primary, shape: BoxShape.circle),
        child: FittedBox(
          child: Padding(
            padding: const EdgeInsets.all(4),
            child: Text(
              initials,
              style: (size > 80 ? context.text.h1 : context.text.h3).copyWith(
                color: c.onBrand,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Exam date with a countdown; tap to set or change it.
class _ExamCountdownCard extends ConsumerWidget {
  const _ExamCountdownCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final date = settings.examDate;
    final days = settings.daysToExam;
    final c = context.colors;
    final t = context.text;
    final (String title, String subtitle) = date == null
        ? ('profile.exam.set'.tr(), 'profile.exam.set_hint'.tr())
        : (
            'profile.exam.on'.tr(
              namedArgs: {'date': formatExamDate(context, date)},
            ),
            switch (days!) {
              < 0 => 'profile.exam.passed'.tr(),
              0 => 'profile.exam.today'.tr(),
              1 => 'profile.exam.one_day'.tr(),
              _ => 'profile.exam.days_left'.tr(namedArgs: {'n': '$days'}),
            },
          );

    Future<void> edit() async {
      final picked = await pickExamDate(context, date);
      if (picked != null) await saveExamDate(ref, picked);
    }

    return AppCard(
      color: c.primarySoft,
      border: false,
      onTap: edit,
      child: Row(
        children: [
          Icon(Icons.event_outlined, color: c.primary),
          const SizedBox(width: Space.x12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: t.bodyStrong),
                Text(
                  subtitle,
                  style: t.caption.copyWith(color: c.textSecondary),
                ),
              ],
            ),
          ),
          const SizedBox(width: Space.x8),
          Text(
            'profile.exam.edit'.tr(),
            style: t.small.copyWith(
              color: c.primary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

/// Share progress towards the next bonus mock exam.
class _InviteCard extends ConsumerWidget {
  const _InviteCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileProvider).value;
    final shares = profile?.shareCount ?? 0;
    final bonus = profile?.bonusMocks ?? 0;
    final c = context.colors;
    final t = context.text;
    return AppCard(
      onTap: () => context.push(Routes.invite),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconTile(
                icon: Icons.group_outlined,
                color: c.success,
                background: c.successSoft,
              ),
              const SizedBox(width: Space.x12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('profile.invite.title'.tr(), style: t.bodyStrong),
                    Text(
                      'profile.invite.progress'.tr(namedArgs: {'n': '$shares'}),
                      style: t.caption.copyWith(color: c.textSecondary),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: Space.x12),
          AppProgressBar(value: shares / sharesPerBonus, color: c.success),
          if (bonus > 0) ...[
            const SizedBox(height: Space.x8),
            Text(
              'profile.invite.bonus'.tr(namedArgs: {'n': '$bonus'}),
              style: t.small.copyWith(
                color: c.success,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Upsell shown to free users.
class _UpgradeCard extends StatelessWidget {
  const _UpgradeCard();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    return AppCard(
      color: c.goldSoft,
      border: false,
      onTap: () => context.push(Routes.paywall),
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
                Text('profile.upgrade.title'.tr(), style: t.bodyStrong),
                Text(
                  'profile.upgrade.body'.tr(),
                  style: t.caption.copyWith(color: c.textSecondary),
                ),
              ],
            ),
          ),
          const SizedBox(width: Space.x8),
          Text(
            'profile.upgrade.cta'.tr(),
            style: t.small.copyWith(color: c.gold, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

/// Figma R07 – guest call to action.
class _GuestCard extends StatelessWidget {
  const _GuestCard();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    // brandSurface stays deep blue in dark mode, so its foreground is white.
    const onBrand = Colors.white;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: c.brandSurface,
        borderRadius: Radii.all(Radii.xl),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconTile(
            icon: Icons.person_outline_rounded,
            size: 48,
            color: onBrand,
            background: onBrand.withValues(alpha: 0.16),
          ),
          const SizedBox(height: Space.x12),
          Text(
            'profile.guest.title'.tr(),
            style: t.h3.copyWith(color: onBrand),
          ),
          const SizedBox(height: Space.x4),
          Text(
            'profile.guest.body'.tr(),
            style: t.small.copyWith(color: onBrand.withValues(alpha: 0.85)),
          ),
          const SizedBox(height: Space.x16),
          AppButton.outline(
            label: 'profile.guest.create'.tr(),
            onPressed: () => context.push(Routes.signUp),
          ),
          const SizedBox(height: Space.x8),
          Center(
            child: Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  'profile.guest.have_account'.tr(),
                  style: t.small.copyWith(
                    color: onBrand.withValues(alpha: 0.85),
                  ),
                ),
                TextButton(
                  onPressed: () => context.push(Routes.login),
                  style: TextButton.styleFrom(
                    minimumSize: const Size(44, 44),
                    foregroundColor: onBrand,
                  ),
                  child: Text(
                    'profile.guest.login'.tr(),
                    style: t.small.copyWith(
                      color: onBrand,
                      fontWeight: FontWeight.w700,
                      decoration: TextDecoration.underline,
                      decorationColor: onBrand,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
