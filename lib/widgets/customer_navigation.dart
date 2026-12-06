import 'package:flutter/material.dart';

import '../data/demo_store.dart';
import '../screens/shop_screen.dart';
import '../screens/qr_scanner_screen.dart';
import '../screens/order_history_screen.dart';
import '../screens/profile_screen.dart';
import 'brand_ui.dart';
import 'shopping_ui.dart';

class CustomerNavigation extends StatelessWidget {
  const CustomerNavigation({
    super.key,
    required this.store,
    required this.index,
  });
  final DemoStore store;
  final int index;
  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: context.andazSurface,
      border: Border(top: BorderSide(color: context.andazLine)),
    ),
    child: SafeArea(
      top: false,
      child: Row(
        children: List.generate(5, (i) {
          const labels = ['Home', 'Shop', 'Verify', 'Orders', 'Profile'];
          const icons = [
            Icons.home_outlined,
            Icons.grid_view_outlined,
            Icons.qr_code_scanner,
            Icons.receipt_long_outlined,
            Icons.person_outline,
          ];
          return Expanded(
            child: Semantics(
              selected: i == index,
              child: InkWell(
                onTap: () {
                  if (i == index) return;
                  if (i == 0) {
                    Navigator.popUntil(
                      context,
                      (r) => r.settings.name == '/home' || r.isFirst,
                    );
                    return;
                  }
                  final Widget screen = switch (i) {
                    1 => ShopScreen(store: store),
                    2 => QrScannerScreen(store: store),
                    3 => OrderHistoryScreen(store: store),
                    _ => ProfileScreen(store: store),
                  };
                  openScreen(context, screen);
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: EdgeInsets.all(i == 2 ? 10 : 5),
                        decoration: i == 2
                            ? BoxDecoration(
                                color: AndazColors.ink,
                                borderRadius: BorderRadius.circular(15),
                              )
                            : null,
                        child: Icon(
                          icons[i],
                          size: 23,
                          color: i == 2
                              ? AndazColors.gold
                              : i == index
                              ? AndazColors.bronze
                              : AndazColors.muted,
                        ),
                      ),
                      if (i != 2)
                        Text(
                          labels[i],
                          style: TextStyle(
                            fontSize: 10,
                            color: i == index
                                ? AndazColors.bronze
                                : AndazColors.muted,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    ),
  );
}
