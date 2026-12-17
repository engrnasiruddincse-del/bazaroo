import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:material_ui/material_ui.dart';

import 'app.dart';

/// Holds all app state. [restart] throws that state away, so nothing from a
/// deleted account or from before a reset stays in memory.
class AppRoot extends StatefulWidget {
  const AppRoot({super.key, required this.overrides});
  final List<Override> overrides;

  static void restart(BuildContext context) =>
      context.findAncestorStateOfType<_AppRootState>()?._restart();

  @override
  State<AppRoot> createState() => _AppRootState();
}

class _AppRootState extends State<AppRoot> {
  int _run = 0;
  bool _closed = false;

  void _restart() {
    // One empty frame, so the old navigator is gone before the new one.
    setState(() => _closed = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      setState(() {
        _run++;
        _closed = false;
      });
    });
  }

  @override
  Widget build(BuildContext context) => _closed
      ? const ColoredBox(color: Colors.white)
      : ProviderScope(
          key: ValueKey(_run),
          overrides: widget.overrides,
          child: const BazarooApp(),
        );
}
