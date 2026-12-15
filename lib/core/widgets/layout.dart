import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../theme/theme_context.dart';
import '../theme/tokens.dart';
import 'buttons.dart';

/// Surface card with the standard 1 px border and radius 20.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(Space.x16),
    this.onTap,
    this.color,
    this.radius = 20,
    this.border = true,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? color;
  final double radius;
  final bool border;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Material(
      color: color ?? c.surface,
      shape: RoundedRectangleBorder(
        borderRadius: Radii.all(radius),
        side: border ? BorderSide(color: c.border) : BorderSide.none,
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

/// Rounded square that holds an icon ("Icon Tile").
class IconTile extends StatelessWidget {
  const IconTile({
    super.key,
    required this.icon,
    this.size = 44,
    this.color,
    this.background,
  });

  final IconData icon;
  final double size;
  final Color? color;
  final Color? background;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: background ?? c.primarySoft,
        borderRadius: Radii.all(size * 0.32),
      ),
      child: Icon(icon, size: size * 0.52, color: color ?? c.primary),
    );
  }
}

/// Figma component "Section Header".
class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Text(title, style: context.text.h3)),
        if (actionLabel != null) LinkText(actionLabel!, onTap: onAction),
      ],
    );
  }
}

/// Figma component "App Bar": circular back button, centred title, optional
/// trailing action.
class AppTopBar extends StatelessWidget implements PreferredSizeWidget {
  const AppTopBar({
    super.key,
    this.title,
    this.showBack = true,
    this.onBack,
    this.action,
    this.backIcon = Icons.chevron_left_rounded,
    this.backTooltip,
  });

  final String? title;
  final bool showBack;
  final VoidCallback? onBack;
  final Widget? action;
  final IconData backIcon;
  final String? backTooltip;

  @override
  Size get preferredSize => const Size.fromHeight(56);

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: SizedBox(
        height: 56,
        child: Padding(
          padding: Space.page,
          child: Row(
            children: [
              if (showBack)
                AppIconButton(
                  icon: context.isRtl && backIcon == Icons.chevron_left_rounded
                      ? Icons.chevron_right_rounded
                      : backIcon,
                  tooltip: backTooltip ??
                      MaterialLocalizations.of(context).backButtonTooltip,
                  onPressed:
                      onBack ??
                      () => context.canPop()
                          ? context.pop()
                          : Navigator.maybePop(context),
                )
              else
                const SizedBox(width: 44),
              Expanded(
                child: Text(
                  title ?? '',
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.text.h3,
                ),
              ),
              action ?? const SizedBox(width: 44),
            ],
          ),
        ),
      ),
    );
  }
}

enum ListRowTrailing { chevron, value, toggle, none }

/// Figma component "List Row" for settings and profile menus.
class AppListRow extends StatelessWidget {
  const AppListRow({
    super.key,
    required this.icon,
    required this.label,
    this.description,
    this.value,
    this.trailing = ListRowTrailing.chevron,
    this.toggled = false,
    this.onTap,
    this.onToggle,
    this.danger = false,
    this.valueColor,
  });

  final IconData icon;
  final String label;
  final String? description;
  final String? value;
  final ListRowTrailing trailing;
  final bool toggled;
  final VoidCallback? onTap;
  final ValueChanged<bool>? onToggle;
  final bool danger;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    final tint = danger ? c.error : c.primary;
    return InkWell(
      onTap: trailing == ListRowTrailing.toggle
          ? () => onToggle?.call(!toggled)
          : onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            IconTile(
              icon: icon,
              size: 36,
              color: tint,
              background: danger ? c.errorSoft : c.primarySoft,
            ),
            const SizedBox(width: Space.x12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: t.bodyStrong.copyWith(
                      color: danger ? c.error : c.textPrimary,
                    ),
                  ),
                  if (description != null)
                    Text(
                      description!,
                      style: t.small.copyWith(color: c.textSecondary),
                    ),
                ],
              ),
            ),
            if (trailing == ListRowTrailing.value && value != null) ...[
              Text(
                value!,
                style: t.small.copyWith(
                  color: valueColor ?? c.textSecondary,
                  fontWeight: valueColor != null ? FontWeight.w700 : null,
                ),
              ),
              const SizedBox(width: 4),
            ],
            if (trailing == ListRowTrailing.chevron ||
                trailing == ListRowTrailing.value)
              Icon(
                context.isRtl
                    ? Icons.chevron_left_rounded
                    : Icons.chevron_right_rounded,
                size: 20,
                color: c.textTertiary,
              ),
            if (trailing == ListRowTrailing.toggle)
              Switch.adaptive(
                value: toggled,
                onChanged: onToggle,
                activeTrackColor: c.primary,
              ),
          ],
        ),
      ),
    );
  }
}

/// Groups list rows in a bordered surface with dividers and an optional
/// uppercase section title.
class AppListGroup extends StatelessWidget {
  const AppListGroup({super.key, required this.children, this.title});

  final String? title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (title != null) ...[
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 4),
            child: Text(
              title!.toUpperCase(),
              style: context.text.overline.copyWith(color: c.textTertiary),
            ),
          ),
          const SizedBox(height: Space.x8),
        ],
        Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: Radii.all(Radii.lg),
            border: Border.all(color: c.border),
          ),
          child: Column(
            children: [
              for (var i = 0; i < children.length; i++) ...[
                children[i],
                if (i < children.length - 1) const Divider(height: 1),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// Standard scrollable page body with page padding and bottom safe area.
class PageBody extends StatelessWidget {
  const PageBody({
    super.key,
    required this.children,
    this.spacing = Space.x16,
    this.padding = const EdgeInsets.fromLTRB(16, 8, 16, 24),
    this.controller,
  });

  final List<Widget> children;
  final double spacing;
  final EdgeInsetsGeometry padding;
  final ScrollController? controller;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      controller: controller,
      padding: padding,
      itemCount: children.length,
      separatorBuilder: (_, _) => SizedBox(height: spacing),
      itemBuilder: (_, i) => children[i],
    );
  }
}

/// Bottom-pinned action area (primary button + optional secondary).
class BottomActions extends StatelessWidget {
  const BottomActions({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: Space.x8),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < children.length; i++) ...[
              children[i],
              if (i < children.length - 1) const SizedBox(height: Space.x8),
            ],
          ],
        ),
      ),
    );
  }
}
