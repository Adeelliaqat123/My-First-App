import 'package:flutter/material.dart';

import '../data/demo_store.dart';
import '../widgets/brand_ui.dart';
import '../widgets/shopping_ui.dart';
import '../widgets/customer_navigation.dart';
import 'shop_screen.dart';
import 'cart_screen.dart';
import 'notifications_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    this.displayName = '',
    this.email = '',
    this.store,
  });
  final DemoStore? store;
  final String displayName, email;
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final DemoStore _store = (widget.store ?? DemoStore.frontend())
    ..displayName = widget.displayName
    ..email = widget.email;
  String _category = 'All';
  @override
  void dispose() {
    if (widget.store == null) _store.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _store,
    builder: (context, _) => Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        toolbarHeight: 90,
        titleSpacing: 20,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _store.displayName.isEmpty
                  ? 'Welcome to ANDAZ'
                  : 'Hello, ${_store.displayName.split(' ').first}',
              style: const TextStyle(fontSize: 11, color: AndazColors.muted),
            ),
            const SizedBox(height: 3),
            const BrandLogo(compact: true),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Notifications',
            onPressed: () =>
                openScreen(context, NotificationsScreen(store: _store)),
            icon: Badge(
              isLabelVisible: _store.unreadNotices > 0,
              label: Text('${_store.unreadNotices}'),
              child: const Icon(Icons.notifications_none_rounded),
            ),
          ),
          IconButton(
            tooltip: 'Shopping bag',
            onPressed: () => openScreen(context, CartScreen(store: _store)),
            icon: Badge(
              isLabelVisible: _store.itemCount > 0,
              label: Text('${_store.itemCount}'),
              child: const Icon(Icons.shopping_bag_outlined),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      bottomNavigationBar: CustomerNavigation(store: _store, index: 0),
      body: ShoppingBody(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ShoppingSyncStatus(store: _store),
            TextField(
              readOnly: true,
              onTap: () => openScreen(context, ShopScreen(store: _store)),
              decoration: const InputDecoration(
                hintText: 'Search clothes, collections...',
                prefixIcon: Icon(Icons.search),
                suffixIcon: Icon(Icons.tune_rounded),
              ),
            ),
            const SizedBox(height: 22),
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Container(
                color: AndazColors.ink,
                child: SizedBox(
                  width: double.infinity,
                  height:
                      180 *
                      MediaQuery.textScalerOf(context).scale(1).clamp(1, 1.5),
                  child: Stack(
                    children: [
                      Positioned(
                        top: 0,
                        bottom: 0,
                        right: 0,
                        width: MediaQuery.sizeOf(context).width * .32,
                        child: const Opacity(
                          opacity: .6,
                          child: FashionImage(
                            'assets/images/ivory_campaign.png',
                            alignment: Alignment.topCenter,
                          ),
                        ),
                      ),
                      Positioned.fill(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                AndazColors.ink,
                                AndazColors.ink.withValues(alpha: .2),
                              ],
                            ),
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'WINTER 2026',
                              style: TextStyle(
                                color: AndazColors.gold,
                                fontSize: 9,
                                letterSpacing: 2,
                              ),
                            ),
                            const SizedBox(height: 10),
                            const EditorialHeading(
                              'Khaddar & Karandi\nCollection',
                              size: 28,
                              color: Colors.white,
                            ),
                            const Spacer(),
                            TextButton(
                              style: TextButton.styleFrom(
                                backgroundColor: AndazColors.cream,
                                foregroundColor: AndazColors.ink,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 18,
                                ),
                              ),
                              onPressed: () => openScreen(
                                context,
                                ShopScreen(store: _store),
                              ),
                              child: const Text(
                                'Shop now',
                                style: TextStyle(fontSize: 11),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 22),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const EditorialHeading('Categories', size: 26),
                TextButton(
                  style: TextButton.styleFrom(
                    minimumSize: Size.zero,
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  onPressed: () =>
                      openScreen(context, ShopScreen(store: _store)),
                  child: const Text('See all', style: TextStyle(fontSize: 11)),
                ),
              ],
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: ['All', 'Women', 'Men', 'Kids']
                    .map(
                      (v) => Padding(
                        padding: const EdgeInsets.only(right: 10),
                        child: ChoiceChip(
                          label: Text(v),
                          selected: _category == v,
                          onSelected: (_) => setState(() => _category = v),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const EditorialHeading('New arrivals', size: 28),
                TextButton(
                  style: TextButton.styleFrom(
                    minimumSize: Size.zero,
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  onPressed: () => openScreen(
                    context,
                    ShopScreen(store: _store, initialCategory: _category),
                  ),
                  child: const Text('See all', style: TextStyle(fontSize: 11)),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (_store.catalogLoading ||
                _store.catalogError != null ||
                _store.products.isEmpty)
              CatalogStatus(store: _store)
            else
              ProductGrid(
                products: _store.products
                    .where((p) => _category == 'All' || p.category == _category)
                    .toList(),
                store: _store,
              ),
            const SizedBox(height: 18),
          ],
        ),
      ),
    ),
  );
}
