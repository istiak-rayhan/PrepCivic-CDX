import 'package:flutter/material.dart';

import '../theme/theme_context.dart';
import '../theme/tokens.dart';
import 'buttons.dart';
import 'layout.dart';

/// Opens a rounded bottom sheet with the standard drag handle and padding.
Future<T?> showAppSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  bool dismissible = true,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    isDismissible: dismissible,
    enableDrag: dismissible,
    useSafeArea: true,
    barrierColor: const Color(0x8C05080F),
    builder: (context) => SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          24,
          0,
          24,
          16 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: builder(context),
      ),
    ),
  );
}

/// Sheet body with a hero icon, title, message and stacked actions – used for
/// confirmations, upsells and destructive actions.
class SheetContent extends StatelessWidget {
  const SheetContent({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    required this.actions,
    this.iconColor,
    this.iconBackground,
    this.extra,
  });

  final IconData icon;
  final String title;
  final String message;
  final List<Widget> actions;
  final Color? iconColor;
  final Color? iconBackground;
  final Widget? extra;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconTile(
          icon: icon,
          size: 64,
          color: iconColor ?? c.primary,
          background: iconBackground ?? c.primarySoft,
        ),
        const SizedBox(height: Space.x16),
        Text(title, textAlign: TextAlign.center, style: context.text.h2),
        const SizedBox(height: Space.x8),
        Text(
          message,
          textAlign: TextAlign.center,
          style: context.text.body.copyWith(color: c.textSecondary),
        ),
        if (extra != null) ...[const SizedBox(height: Space.x16), extra!],
        const SizedBox(height: Space.x20),
        for (var i = 0; i < actions.length; i++) ...[
          actions[i],
          if (i < actions.length - 1) const SizedBox(height: Space.x8),
        ],
      ],
    );
  }
}

/// Simple yes/no confirmation sheet. Resolves to true when confirmed.
Future<bool> confirmSheet(
  BuildContext context, {
  required IconData icon,
  required String title,
  required String message,
  required String confirmLabel,
  required String cancelLabel,
  bool destructive = false,
}) async {
  final c = context.colors;
  final result = await showAppSheet<bool>(
    context,
    builder: (context) => SheetContent(
      icon: icon,
      title: title,
      message: message,
      iconColor: destructive ? c.error : c.warning,
      iconBackground: destructive ? c.errorSoft : c.warningSoft,
      actions: [
        AppButton(
          label: confirmLabel,
          variant: destructive
              ? AppButtonVariant.danger
              : AppButtonVariant.primary,
          onPressed: () => Navigator.pop(context, true),
        ),
        AppButton.ghost(
          label: cancelLabel,
          onPressed: () => Navigator.pop(context, false),
        ),
      ],
    ),
  );
  return result ?? false;
}

/// Shows a themed snackbar message.
void showToast(BuildContext context, String message, {bool error = false}) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: error ? context.colors.error : null,
      ),
    );
}
