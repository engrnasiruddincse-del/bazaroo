import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../services/map_service.dart';
import '../theme/app_colors.dart';

/// Puts a red "ইন্টারনেট নেই" bar above every page while the phone is offline.
///
/// It opens a connection to the map server the app already uses: every 30
/// seconds while online, every 8 while offline, and only while the app is
/// on screen.
class OfflineBanner extends StatefulWidget {
  const OfflineBanner({super.key, required this.child});
  final Widget child;

  @override
  State<OfflineBanner> createState() => _OfflineBannerState();
}

class _OfflineBannerState extends State<OfflineBanner> {
  static final _host = Uri.parse(MapService.tileUrl).host;

  /// Tests and the web have no sockets to try.
  static final _enabled =
      !kIsWeb && !Platform.environment.containsKey('FLUTTER_TEST');

  bool _online = true;
  bool _checking = false;
  int _fails = 0;
  Timer? _timer;
  AppLifecycleListener? _lifecycle;

  @override
  void initState() {
    super.initState();
    if (!_enabled) return;
    _lifecycle = AppLifecycleListener(
      onResume: _check,
      onPause: () => _timer?.cancel(),
    );
    _check();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _lifecycle?.dispose();
    super.dispose();
  }

  Future<void> _check() async {
    if (_checking) return;
    _checking = true;
    _timer?.cancel();
    var ok = false;
    try {
      final socket = await Socket.connect(
        _host,
        443,
        timeout: const Duration(seconds: 5),
      );
      socket.destroy();
      ok = true;
    } catch (_) {}
    _checking = false;
    if (!mounted) return;
    // One failure can be a slow moment; two in a row is offline.
    _fails = ok ? 0 : _fails + 1;
    final online = ok || _fails < 2;
    if (online != _online) setState(() => _online = online);
    _timer = Timer(Duration(seconds: online ? 30 : 8), _check);
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    // Always the same two children, so the pages below keep their state.
    return Column(
      children: [
        if (_online) const SizedBox.shrink() else _bar(context),
        Expanded(
          child: MediaQuery(
            data: _online ? mq : mq.removePadding(removeTop: true),
            child: widget.child,
          ),
        ),
      ],
    );
  }

  Widget _bar(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Material(
      color: AppColors.error,
      child: SafeArea(
        bottom: false,
        child: InkWell(
          onTap: _check,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                const Icon(
                  Icons.wifi_off_rounded,
                  color: Colors.white,
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'ইন্টারনেট নেই। সংযোগ এলে নিজে থেকেই ঠিক হবে।',
                    style: t.bodyMedium?.copyWith(color: Colors.white),
                  ),
                ),
                Text(
                  'আবার দেখুন',
                  style: t.labelLarge?.copyWith(
                    color: Colors.white,
                    decoration: TextDecoration.underline,
                    decorationColor: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
