import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/config.dart';
import '../../core/widgets/ui.dart';

/// "By continuing you agree to our Terms and Privacy Policy" with links.
class LegalText extends StatefulWidget {
  const LegalText({super.key, this.prefixKey = 'auth.legal_prefix'});
  final String prefixKey;

  @override
  State<LegalText> createState() => _LegalTextState();
}

class _LegalTextState extends State<LegalText> {
  late final _terms = TapGestureRecognizer()
    ..onTap = () => launchUrl(Uri.parse(AppConfig.termsUrl));
  late final _privacy = TapGestureRecognizer()
    ..onTap = () => launchUrl(Uri.parse(AppConfig.privacyUrl));

  @override
  void dispose() {
    _terms.dispose();
    _privacy.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final base = context.text.caption.copyWith(color: c.textTertiary);
    final link = base.copyWith(
      color: c.primary,
      decoration: TextDecoration.underline,
    );
    return Text.rich(
      TextSpan(
        style: base,
        children: [
          TextSpan(text: '${widget.prefixKey.tr()} '),
          TextSpan(text: 'auth.terms'.tr(), style: link, recognizer: _terms),
          TextSpan(text: ' ${'common.and'.tr()} '),
          TextSpan(text: 'auth.privacy'.tr(), style: link, recognizer: _privacy),
          const TextSpan(text: '.'),
        ],
      ),
      textAlign: TextAlign.center,
    );
  }
}
