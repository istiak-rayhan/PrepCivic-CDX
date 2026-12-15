import 'package:flutter/material.dart';

import '../theme/theme_context.dart';
import '../theme/tokens.dart';

/// Figma component "Input": label above a 56 px field with a leading icon.
/// Focus and error states come from the field itself.
class AppTextField extends StatefulWidget {
  const AppTextField({
    super.key,
    required this.label,
    this.controller,
    this.hint,
    this.icon,
    this.errorText,
    this.helperText,
    this.obscure = false,
    this.keyboardType,
    this.textInputAction,
    this.autofillHints,
    this.onSubmitted,
    this.onChanged,
    this.enabled = true,
    this.readOnly = false,
    this.onTap,
    this.trailing,
  });

  final String label;
  final TextEditingController? controller;
  final String? hint;
  final IconData? icon;
  final String? errorText;
  final String? helperText;
  final bool obscure;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final Iterable<String>? autofillHints;
  final ValueChanged<String>? onSubmitted;
  final ValueChanged<String>? onChanged;
  final bool enabled;
  final bool readOnly;
  final VoidCallback? onTap;
  final Widget? trailing;

  @override
  State<AppTextField> createState() => _AppTextFieldState();
}

class _AppTextFieldState extends State<AppTextField> {
  late bool _hidden = widget.obscure;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    OutlineInputBorder border(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: Radii.all(Radii.md),
          borderSide: BorderSide(color: color, width: width),
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(widget.label, style: t.small.copyWith(color: c.textSecondary)),
        const SizedBox(height: Space.x8),
        TextField(
          controller: widget.controller,
          obscureText: _hidden,
          enabled: widget.enabled,
          readOnly: widget.readOnly,
          onTap: widget.onTap,
          keyboardType: widget.keyboardType,
          textInputAction: widget.textInputAction,
          autofillHints: widget.autofillHints,
          onSubmitted: widget.onSubmitted,
          onChanged: widget.onChanged,
          style: t.body.copyWith(color: c.textPrimary),
          decoration: InputDecoration(
            filled: true,
            fillColor: c.surface,
            hintText: widget.hint,
            hintStyle: t.body.copyWith(color: c.textTertiary),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: Space.x16,
              vertical: 18,
            ),
            prefixIcon: widget.icon == null
                ? null
                : Icon(widget.icon, size: 20, color: c.textTertiary),
            suffixIcon: widget.obscure
                ? IconButton(
                    tooltip: _hidden ? 'Show password' : 'Hide password',
                    icon: Icon(
                      _hidden
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                      color: c.textTertiary,
                    ),
                    onPressed: () => setState(() => _hidden = !_hidden),
                  )
                : widget.trailing,
            enabledBorder: border(c.border),
            disabledBorder: border(c.border),
            focusedBorder: border(c.primary, 2),
            errorBorder: border(c.error, 2),
            focusedErrorBorder: border(c.error, 2),
            errorText: widget.errorText,
            errorStyle: t.caption.copyWith(color: c.error),
            errorMaxLines: 3,
            helperText: widget.helperText,
            helperStyle: t.caption.copyWith(color: c.textSecondary),
            helperMaxLines: 3,
          ),
        ),
      ],
    );
  }
}

/// Figma component "Checkbox" with a tappable label.
class AppCheckbox extends StatelessWidget {
  const AppCheckbox({
    super.key,
    required this.value,
    required this.onChanged,
    required this.label,
  });

  final bool value;
  final ValueChanged<bool> onChanged;
  final Widget label;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return MergeSemantics(
      child: InkWell(
        onTap: () => onChanged(!value),
        borderRadius: Radii.all(Radii.sm),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            children: [
              AnimatedContainer(
                duration: Motion.fast,
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color: value ? c.primary : c.surface,
                  borderRadius: Radii.all(7),
                  border: value
                      ? null
                      : Border.all(color: c.borderStrong, width: 2),
                ),
                child: value
                    ? Icon(Icons.check_rounded, size: 16, color: c.onBrand)
                    : null,
              ),
              const SizedBox(width: Space.x12),
              Expanded(child: label),
            ],
          ),
        ),
      ),
    );
  }
}

/// Four-segment password strength meter (length, digit, letter, symbol).
class PasswordStrength extends StatelessWidget {
  const PasswordStrength({super.key, required this.password, this.label});

  final String password;
  final String Function(int score)? label;

  static int score(String p) {
    var s = 0;
    if (p.length >= 8) s++;
    if (RegExp(r'\d').hasMatch(p)) s++;
    if (RegExp(r'[A-Za-z]').hasMatch(p)) s++;
    if (RegExp(r'[^A-Za-z0-9]').hasMatch(p) || p.length >= 12) s++;
    return p.isEmpty ? 0 : s;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final s = score(password);
    final color = switch (s) {
      <= 1 => c.error,
      2 => c.warning,
      _ => c.success,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            for (var i = 0; i < 4; i++) ...[
              Expanded(
                child: AnimatedContainer(
                  duration: Motion.fast,
                  height: 4,
                  decoration: BoxDecoration(
                    color: i < s ? color : c.border,
                    borderRadius: Radii.all(2),
                  ),
                ),
              ),
              if (i < 3) const SizedBox(width: 6),
            ],
          ],
        ),
        if (label != null && password.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(label!(s), style: context.text.caption.copyWith(color: color)),
        ],
      ],
    );
  }
}
