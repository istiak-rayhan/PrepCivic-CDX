import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/widgets.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/config.dart';
import '../../core/widgets/ui.dart';

/// Opens [url] in the browser; shows a toast if nothing can handle it.
Future<void> openExternalUrl(BuildContext context, String url) =>
    _open(context, Uri.parse(url), LaunchMode.externalApplication);

/// Opens the mail app addressed to support, optionally with a subject.
Future<void> openSupportEmail(BuildContext context, {String? subject}) => _open(
  context,
  Uri(
    scheme: 'mailto',
    path: AppConfig.supportEmail,
    // Encode manually: queryParameters would turn spaces into '+'.
    query: subject == null ? null : 'subject=${Uri.encodeComponent(subject)}',
  ),
  LaunchMode.platformDefault,
);

Future<void> _open(BuildContext context, Uri uri, LaunchMode mode) async {
  var opened = false;
  try {
    opened = await launchUrl(uri, mode: mode);
  } catch (error) {
    debugPrint('Could not open $uri: $error');
  }
  if (!opened && context.mounted) {
    showToast(context, 'settings.link_failed'.tr(), error: true);
  }
}
