import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';

import '../utils/app_features.dart';
import 'brand_ui.dart';

/// Shows a slim bar on every screen while the phone has no network.
class ConnectionBanner extends StatefulWidget {
  const ConnectionBanner({super.key, required this.child});
  final Widget child;

  /// Current connection state, for screens that show sync status.
  static final online = ValueNotifier<bool>(true);

  @override
  State<ConnectionBanner> createState() => _ConnectionBannerState();
}

class _ConnectionBannerState extends State<ConnectionBanner> {
  StreamSubscription<List<ConnectivityResult>>? _subscription;

  @override
  void initState() {
    super.initState();
    if (!AppFeatures.liveServices) return;
    final connectivity = Connectivity();
    _subscription = connectivity.onConnectivityChanged.listen(
      _update,
      onError: (Object _) {},
    );
    connectivity.checkConnectivity().then(_update).catchError((Object _) {});
  }

  void _update(List<ConnectivityResult> results) {
    final online = results.any((r) => r != ConnectivityResult.none);
    if (online != ConnectionBanner.online.value) {
      ConnectionBanner.online.value = online;
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
    valueListenable: ConnectionBanner.online,
    builder: (context, online, _) => Column(
      children: [
        if (!online)
          Semantics(
            liveRegion: true,
            child: Material(
              color: AndazColors.ink,
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  child: Row(
                    children: const [
                      Icon(Icons.wifi_off, size: 16, color: AndazColors.gold),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          "You're offline. Your bag and orders are kept and will sync when you reconnect.",
                          style: TextStyle(
                            color: AndazColors.cream,
                            fontSize: 11,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        Expanded(
          child: online
              ? widget.child
              : MediaQuery.removePadding(
                  context: context,
                  removeTop: true,
                  child: widget.child,
                ),
        ),
      ],
    ),
  );
}
