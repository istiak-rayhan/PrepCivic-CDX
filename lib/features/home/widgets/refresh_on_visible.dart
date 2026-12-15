import 'package:flutter/widgets.dart';

/// Calls [onVisible] when the subtree becomes visible again: when its tab is
/// re-selected (StatefulShellRoute mutes hidden branches with [TickerMode]),
/// when a covering full-screen route is popped, or when the app resumes.
/// Nothing is called on the first build.
class RefreshOnVisible extends StatefulWidget {
  const RefreshOnVisible({
    super.key,
    required this.onVisible,
    required this.child,
  });

  final VoidCallback onVisible;
  final Widget child;

  @override
  State<RefreshOnVisible> createState() => _RefreshOnVisibleState();
}

class _RefreshOnVisibleState extends State<RefreshOnVisible>
    with WidgetsBindingObserver {
  bool? _active;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final active = TickerMode.valuesOf(context).enabled;
    if (_active == false && active) _notify();
    _active = active;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _active == true) _notify();
  }

  // Providers must not be invalidated while the tree is building.
  void _notify() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (mounted) widget.onVisible();
  });

  @override
  Widget build(BuildContext context) => widget.child;
}
