import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../theme/theme_context.dart';
import '../theme/tokens.dart';
import 'buttons.dart';
import 'layout.dart';

/// Centered loading indicator with optional message.
class LoadingView extends StatelessWidget {
  const LoadingView({super.key, this.message});
  final String? message;

  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const CircularProgressIndicator(),
        if (message != null) ...[
          const SizedBox(height: Space.x16),
          Text(
            message!,
            textAlign: TextAlign.center,
            style: context.text.small.copyWith(
              color: context.colors.textSecondary,
            ),
          ),
        ],
      ],
    ),
  );
}

/// Empty / error / offline state with icon, title, message and an action.
class MessageView extends StatelessWidget {
  const MessageView({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.actionLabel,
    this.onAction,
    this.tone,
  });

  /// Generic recoverable error with a retry button.
  factory MessageView.error({Key? key, required VoidCallback onRetry}) =>
      MessageView(
        key: key,
        icon: Icons.cloud_off_rounded,
        title: 'common.error_title'.tr(),
        message: 'common.error_message'.tr(),
        actionLabel: 'common.retry'.tr(),
        onAction: onRetry,
      );

  final IconData icon;
  final String title;
  final String? message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final Color? tone;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(Space.x24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconTile(
              icon: icon,
              size: 72,
              color: tone ?? c.primary,
              background: (tone ?? c.primary).withValues(alpha: 0.12),
            ),
            const SizedBox(height: Space.x16),
            Text(title, textAlign: TextAlign.center, style: context.text.h3),
            if (message != null) ...[
              const SizedBox(height: Space.x8),
              Text(
                message!,
                textAlign: TextAlign.center,
                style: context.text.body.copyWith(color: c.textSecondary),
              ),
            ],
            if (actionLabel != null) ...[
              const SizedBox(height: Space.x20),
              AppButton(
                label: actionLabel!,
                onPressed: onAction,
                expand: false,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Renders an AsyncValue-like triple without depending on Riverpod here.
class AsyncBody<T> extends StatelessWidget {
  const AsyncBody({
    super.key,
    required this.snapshot,
    required this.builder,
    required this.onRetry,
  });

  final AsyncSnapshot<T> snapshot;
  final Widget Function(T data) builder;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    if (snapshot.hasError) return MessageView.error(onRetry: onRetry);
    if (!snapshot.hasData) return const LoadingView();
    return builder(snapshot.data as T);
  }
}
