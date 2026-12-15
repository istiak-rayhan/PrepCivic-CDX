import 'package:flutter/material.dart';

import '../../core/widgets/ui.dart';

/// Temporary body for screens that are built in a later phase.
class PlaceholderScreen extends StatelessWidget {
  const PlaceholderScreen({super.key, required this.name});
  final String name;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppTopBar(title: name, showBack: Navigator.canPop(context)),
    body: MessageView(icon: Icons.construction_rounded, title: name),
  );
}
