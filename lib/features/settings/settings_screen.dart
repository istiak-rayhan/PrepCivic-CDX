import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/config.dart';
import '../../app/providers.dart';
import '../../app/routes.dart';
import '../../app/session.dart';
import '../../app/settings.dart';
import '../../core/l10n/languages.dart';
import '../../core/widgets/ui.dart';
import '../premium/purchase_flow.dart';
import 'delete_account_sheet.dart';
import 'external_links.dart';
import 'settings_providers.dart';

/// Figma R02. Preferences, purchases, support, legal and account actions.
class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _restoring = false;

  static String themeLabel(ThemeMode mode) => switch (mode) {
    ThemeMode.light => 'settings.theme.light'.tr(),
    ThemeMode.dark => 'settings.theme.dark'.tr(),
    ThemeMode.system => 'settings.theme.system'.tr(),
  };

  Future<void> _pickTheme() async {
    final current = ref.read(settingsProvider).themeMode;
    final picked = await showAppSheet<ThemeMode>(
      context,
      builder: (context) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'settings.appearance'.tr(),
            textAlign: TextAlign.center,
            style: context.text.h2,
          ),
          const SizedBox(height: Space.x16),
          for (final (mode, icon) in const [
            (ThemeMode.system, Icons.brightness_auto_outlined),
            (ThemeMode.light, Icons.light_mode_outlined),
            (ThemeMode.dark, Icons.dark_mode_outlined),
          ]) ...[
            SelectableOption(
              title: themeLabel(mode),
              leading: IconTile(icon: icon, size: 44),
              selected: mode == current,
              onTap: () => Navigator.pop(context, mode),
            ),
            const SizedBox(height: Space.x8),
          ],
        ],
      ),
    );
    if (picked != null) {
      await ref.read(settingsProvider.notifier).setThemeMode(picked);
    }
  }

  Future<void> _restore() async {
    if (_restoring) return;
    setState(() => _restoring = true);
    final session = ref.read(sessionProvider.notifier);
    final result = await restorePurchases(ref.read(billingClientProvider));
    if (result.outcome == RestoreOutcome.restored) {
      session.applyTier(result.tier);
    }
    if (!mounted) return;
    setState(() => _restoring = false);
    showToast(
      context,
      result.messageKey.tr(),
      error: result.outcome != RestoreOutcome.restored,
    );
  }

  Future<void> _logOut() async {
    final confirmed = await confirmSheet(
      context,
      icon: Icons.logout_rounded,
      title: 'settings.logout_confirm.title'.tr(),
      message: 'settings.logout_confirm.message'.tr(),
      confirmLabel: 'settings.logout_confirm.confirm'.tr(),
      cancelLabel: 'common.cancel'.tr(),
    );
    if (!confirmed) return;
    try {
      await ref.read(authRepositoryProvider).signOut();
      // The router follows the session to the auth hub.
      await ref.read(sessionProvider.notifier).refresh();
    } catch (error) {
      debugPrint('Sign-out failed: $error');
      if (mounted) showToast(context, 'settings.error'.tr(), error: true);
    }
  }

  Future<void> _deleteAccount() async {
    final deleted = await showDeleteAccountSheet(context);
    if (!deleted) return;
    if (mounted) showToast(context, 'settings.delete.done'.tr());
    await ref.read(sessionProvider.notifier).refresh();
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final session = ref.watch(sessionProvider);
    final version = ref.watch(appVersionProvider).value;
    final c = context.colors;
    final guest = session.isGuest || !session.isSignedIn;
    final translation = settings.translationLanguage;

    return Scaffold(
      appBar: AppTopBar(title: 'settings.title'.tr()),
      body: PageBody(
        spacing: Space.x20,
        children: [
          AppListGroup(
            title: 'settings.groups.preferences'.tr(),
            children: [
              AppListRow(
                icon: Icons.language_rounded,
                label: 'settings.app_language'.tr(),
                trailing: ListRowTrailing.value,
                value: AppLanguage.of(context.locale.languageCode).nativeName,
                onTap: () => context.push(Routes.appLanguage),
              ),
              AppListRow(
                icon: Icons.translate_rounded,
                label: 'settings.translation_language'.tr(),
                description: 'settings.translation_sub'.tr(),
                trailing: ListRowTrailing.value,
                value: translation == 'fr'
                    ? 'settings.translation_none'.tr()
                    : AppLanguage.of(translation).nativeName,
                onTap: () => context.push(Routes.translationLanguage),
              ),
              AppListRow(
                icon: Icons.dark_mode_outlined,
                label: 'settings.appearance'.tr(),
                trailing: ListRowTrailing.value,
                value: themeLabel(settings.themeMode),
                onTap: _pickTheme,
              ),
              AppListRow(
                icon: Icons.subtitles_outlined,
                label: 'settings.show_translations'.tr(),
                description: 'settings.show_translations_sub'.tr(),
                trailing: ListRowTrailing.toggle,
                toggled: settings.showTranslations,
                onToggle: ref
                    .read(settingsProvider.notifier)
                    .setShowTranslations,
              ),
            ],
          ),
          AppListGroup(
            title: 'settings.groups.purchases'.tr(),
            children: [
              AppListRow(
                icon: Icons.workspace_premium_outlined,
                label: 'settings.your_plan'.tr(),
                trailing: ListRowTrailing.value,
                value: session.isPremium
                    ? planTitle(session.tier)
                    : 'common.free'.tr(),
                valueColor: session.isPremium ? c.gold : null,
                onTap: session.isPremium
                    ? null
                    : () => context.push(Routes.paywall),
              ),
              AppListRow(
                icon: Icons.restore_rounded,
                label: 'settings.restore'.tr(),
                description: _restoring ? 'settings.restoring'.tr() : null,
                onTap: _restoring ? null : _restore,
              ),
            ],
          ),
          AppListGroup(
            title: 'settings.groups.support'.tr(),
            children: [
              AppListRow(
                icon: Icons.help_outline_rounded,
                label: 'settings.help'.tr(),
                onTap: () => openSupportEmail(
                  context,
                  subject: 'settings.help_subject'.tr(),
                ),
              ),
              AppListRow(
                icon: Icons.chat_bubble_outline_rounded,
                label: 'settings.contact'.tr(),
                description: AppConfig.supportEmail,
                onTap: () => openSupportEmail(
                  context,
                  subject: 'settings.contact_subject'.tr(),
                ),
              ),
            ],
          ),
          AppListGroup(
            title: 'settings.groups.legal'.tr(),
            children: [
              AppListRow(
                icon: Icons.shield_outlined,
                label: 'settings.privacy'.tr(),
                onTap: () => openExternalUrl(context, AppConfig.privacyUrl),
              ),
              AppListRow(
                icon: Icons.description_outlined,
                label: 'settings.terms'.tr(),
                onTap: () => openExternalUrl(context, AppConfig.termsUrl),
              ),
            ],
          ),
          AppListGroup(
            title: 'settings.groups.account'.tr(),
            children: guest
                ? [
                    AppListRow(
                      icon: Icons.person_add_alt_rounded,
                      label: 'settings.create_account'.tr(),
                      description: 'settings.create_account_sub'.tr(),
                      onTap: () => context.push(Routes.signUp),
                    ),
                  ]
                : [
                    AppListRow(
                      icon: Icons.logout_rounded,
                      label: 'settings.logout'.tr(),
                      onTap: _logOut,
                    ),
                    AppListRow(
                      icon: Icons.delete_outline_rounded,
                      label: 'settings.delete.row'.tr(),
                      description: 'settings.delete.row_sub'.tr(),
                      danger: true,
                      onTap: _deleteAccount,
                    ),
                  ],
          ),
          if (version != null)
            Text(
              'settings.version'.tr(namedArgs: {'version': version}),
              textAlign: TextAlign.center,
              style: context.text.caption.copyWith(color: c.textTertiary),
            ),
        ],
      ),
    );
  }
}
