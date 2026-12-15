import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/widgets/ui.dart';

/// Bottom-navigation shell: Home · Practice · Exam · Progress · Profile.
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  static const _items = [
    (Icons.home_outlined, Icons.home_rounded, 'nav.home'),
    (Icons.menu_book_outlined, Icons.menu_book_rounded, 'nav.practice'),
    (Icons.assignment_outlined, Icons.assignment_rounded, 'nav.exam'),
    (Icons.insights_outlined, Icons.insights_rounded, 'nav.progress'),
    (Icons.person_outline_rounded, Icons.person_rounded, 'nav.profile'),
  ];

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Scaffold(
      body: shell,
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          color: c.surface,
          border: Border(top: BorderSide(color: c.border)),
        ),
        child: NavigationBarTheme(
          data: NavigationBarThemeData(
            backgroundColor: c.surface,
            surfaceTintColor: Colors.transparent,
            indicatorColor: c.primarySoft,
            height: 68,
            labelTextStyle: WidgetStateProperty.resolveWith(
              (states) => context.text.caption.copyWith(
                color: states.contains(WidgetState.selected)
                    ? c.primary
                    : c.textTertiary,
                fontWeight: states.contains(WidgetState.selected)
                    ? FontWeight.w700
                    : FontWeight.w500,
              ),
            ),
            iconTheme: WidgetStateProperty.resolveWith(
              (states) => IconThemeData(
                size: 22,
                color: states.contains(WidgetState.selected)
                    ? c.primary
                    : c.textTertiary,
              ),
            ),
          ),
          child: NavigationBar(
            selectedIndex: shell.currentIndex,
            onDestinationSelected: (i) =>
                shell.goBranch(i, initialLocation: i == shell.currentIndex),
            destinations: [
              for (final (icon, active, label) in _items)
                NavigationDestination(
                  icon: Icon(icon),
                  selectedIcon: Icon(active),
                  label: label.tr(),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
