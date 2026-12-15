import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';

import '../../app/config.dart';
import '../../app/providers.dart';
import '../../app/routes.dart';
import '../../app/session.dart';
import '../../core/widgets/ui.dart';
import 'profile_providers.dart';

/// Figma R05. A share only counts once the share sheet reports that the user
/// actually picked a target ([ShareResultStatus.success]); dismissing the
/// sheet or an undeterminable result records nothing.
class InviteScreen extends ConsumerStatefulWidget {
  const InviteScreen({super.key});

  static const shareButtonKey = Key('invite.share');

  @override
  ConsumerState<InviteScreen> createState() => _InviteScreenState();
}

class _InviteScreenState extends ConsumerState<InviteScreen> {
  final _shareButton = GlobalKey();
  bool _sharing = false;

  static const _link = AppConfig.inviteBaseUrl;

  Future<void> _copy() async {
    await Clipboard.setData(const ClipboardData(text: _link));
    if (mounted) showToast(context, 'profile.invite_screen.copied'.tr());
  }

  Rect? _origin() {
    final box = _shareButton.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return null;
    return box.localToGlobal(Offset.zero) & box.size;
  }

  Future<void> _share() async {
    if (_sharing) return;
    setState(() => _sharing = true);
    final session = ref.read(sessionProvider);
    final canEarn = session.isSignedIn && !session.isGuest;
    final before = ref.read(profileProvider).value?.bonusMocks ?? 0;
    try {
      final status = await ref.read(inviteSharerProvider)(
        ShareParams(
          text: 'profile.invite_screen.share_text'.tr(
            namedArgs: {'url': _link},
          ),
          subject: 'profile.invite_screen.share_subject'.tr(),
          sharePositionOrigin: _origin(),
        ),
      );
      if (status != ShareResultStatus.success || !canEarn) return;
      try {
        final updated = await ref.read(profileRepositoryProvider).recordShare();
        ref.invalidate(profileProvider);
        if (mounted && (updated?.bonusMocks ?? 0) > before) {
          showToast(context, 'profile.invite_screen.reward'.tr());
        }
      } catch (error) {
        debugPrint('Recording the share failed: $error');
        if (mounted) {
          showToast(
            context,
            'profile.invite_screen.record_failed'.tr(),
            error: true,
          );
        }
      }
    } catch (error) {
      debugPrint('Share sheet failed: $error');
      if (mounted) showToast(context, 'settings.error'.tr(), error: true);
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(sessionProvider);
    final canEarn = session.isSignedIn && !session.isGuest;
    final profile = ref.watch(profileProvider).value;
    final shares = (profile?.shareCount ?? 0).clamp(0, sharesPerBonus);
    final bonus = profile?.bonusMocks ?? 0;
    final c = context.colors;
    final t = context.text;

    return Scaffold(
      appBar: AppTopBar(title: 'profile.invite_screen.title'.tr()),
      body: Column(
        children: [
          Expanded(
            child: PageBody(
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: c.successSoft,
                    borderRadius: Radii.all(Radii.xl),
                  ),
                  child: Column(
                    children: [
                      IconTile(
                        icon: Icons.group_outlined,
                        size: 64,
                        color: c.success,
                        background: c.surface,
                      ),
                      const SizedBox(height: Space.x12),
                      Text(
                        'profile.invite_screen.hero_title'.tr(),
                        textAlign: TextAlign.center,
                        style: t.h2,
                      ),
                      const SizedBox(height: Space.x4),
                      Text(
                        'profile.invite_screen.hero_body'.tr(),
                        textAlign: TextAlign.center,
                        style: t.small.copyWith(color: c.textSecondary),
                      ),
                      const SizedBox(height: Space.x16),
                      if (canEarn) ...[
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'profile.invite_screen.progress'.tr(
                                  namedArgs: {'n': '$shares'},
                                ),
                                style: t.small.copyWith(
                                  color: c.textPrimary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            Text(
                              'profile.invite_screen.remaining'.tr(
                                namedArgs: {'n': '${sharesPerBonus - shares}'},
                              ),
                              style: t.small.copyWith(color: c.success),
                            ),
                          ],
                        ),
                        const SizedBox(height: Space.x8),
                        AppProgressBar(
                          value: shares / sharesPerBonus,
                          color: c.success,
                          trackColor: c.surface,
                        ),
                        if (bonus > 0) ...[
                          const SizedBox(height: Space.x12),
                          Text(
                            'profile.invite_screen.bonus'.tr(
                              namedArgs: {'n': '$bonus'},
                            ),
                            style: t.small.copyWith(
                              color: c.success,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ] else ...[
                        Text(
                          'profile.invite_screen.guest'.tr(),
                          textAlign: TextAlign.center,
                          style: t.small.copyWith(color: c.textPrimary),
                        ),
                        const SizedBox(height: Space.x12),
                        AppButton.outline(
                          label: 'profile.guest.create'.tr(),
                          onPressed: () => context.push(Routes.signUp),
                        ),
                      ],
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'profile.invite_screen.link_label'.tr(),
                      style: t.small.copyWith(color: c.textSecondary),
                    ),
                    const SizedBox(height: Space.x8),
                    AppCard(
                      padding: const EdgeInsetsDirectional.fromSTEB(
                        16,
                        8,
                        8,
                        8,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Directionality(
                              textDirection: TextDirection.ltr,
                              child: SelectableText(_link, style: t.bodyStrong),
                            ),
                          ),
                          const SizedBox(width: Space.x8),
                          AppButton.secondary(
                            label: 'profile.invite_screen.copy'.tr(),
                            icon: Icons.copy_rounded,
                            expand: false,
                            onPressed: _copy,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('profile.invite_screen.how'.tr(), style: t.title),
                      for (final (i, key) in const [
                        (1, 'profile.invite_screen.step1'),
                        (2, 'profile.invite_screen.step2'),
                        (3, 'profile.invite_screen.step3'),
                      ]) ...[
                        const SizedBox(height: Space.x12),
                        Row(
                          children: [
                            Container(
                              width: 28,
                              height: 28,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: c.primarySoft,
                                shape: BoxShape.circle,
                              ),
                              child: Text(
                                '$i',
                                style: t.caption.copyWith(
                                  color: c.primary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            const SizedBox(width: Space.x12),
                            Expanded(child: Text(key.tr(), style: t.small)),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          BottomActions(
            children: [
              KeyedSubtree(
                key: _shareButton,
                child: AppButton(
                  key: InviteScreen.shareButtonKey,
                  label: 'profile.invite_screen.share'.tr(),
                  icon: Icons.ios_share_rounded,
                  loading: _sharing,
                  onPressed: _share,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
