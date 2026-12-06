import 'package:flutter/material.dart';

import '../data/demo_store.dart';
import '../widgets/brand_ui.dart';
import '../widgets/reference_ui.dart';
import '../widgets/shopping_ui.dart';
import 'product_details_screen.dart';
import 'shop_screen.dart';

class WishlistScreen extends StatelessWidget {
  const WishlistScreen({super.key, required this.store});
  final DemoStore store;
  Future<void> _move(BuildContext context, List<DemoProduct> products) async {
    final sizes = {
      for (final p in products) p.id: p.sizes[p.sizes.length ~/ 2],
    };
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (c) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: StatefulBuilder(
            builder: (c, setState) => Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const EditorialHeading('Choose your sizes', size: 28),
                Flexible(
                  child: SingleChildScrollView(
                    child: Column(
                      children: products
                          .map(
                            (p) => ListTile(
                              contentPadding: EdgeInsets.zero,
                              title: Text(
                                p.name,
                                style: const TextStyle(fontSize: 12),
                              ),
                              trailing: DropdownButton<String>(
                                value: sizes[p.id],
                                items: p.sizes
                                    .map(
                                      (s) => DropdownMenuItem(
                                        value: s,
                                        child: Text(s),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (s) =>
                                    setState(() => sizes[p.id] = s!),
                              ),
                            ),
                          )
                          .toList(),
                    ),
                  ),
                ),
                ElevatedButton(
                  onPressed: () {
                    int added = 0;
                    for (final p in products) {
                      if (store.addToCart(p, sizes[p.id]!, 1)) {
                        store.toggleFavourite(p.id);
                        added++;
                      }
                    }
                    Navigator.pop(c);
                    previewMessage(
                      context,
                      '$added styles moved to your local bag. Stock limits apply.',
                    );
                  },
                  child: const Text('Move to cart'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store,
    builder: (context, _) => Scaffold(
      appBar: referenceAppBar(
        'Favorites',
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 20),
            child: Center(
              child: Text(
                '${store.favourites.length} items',
                style: const TextStyle(fontSize: 12),
              ),
            ),
          ),
        ],
      ),
      body: ShoppingBody(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ShoppingSyncStatus(store: store),
            if (store.favourites.isEmpty)
              EmptyShoppingState(
                icon: Icons.favorite_border,
                title: 'A little inspiration?',
                message: 'Tap the heart on a style you love.',
                action: 'Explore the collection',
                onAction: () => openScreen(context, ShopScreen(store: store)),
              ),
            ...store.favourites.map(
              (p) => Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: ReferencePanel(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      GestureDetector(
                        onTap: () => openScreen(
                          context,
                          ProductDetailsScreen(product: p, store: store),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: SizedBox(
                            width: 76,
                            height: 114,
                            child: FashionImage(p.image),
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              p.name,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              '${p.category} Â· ${p.color}',
                              style: const TextStyle(
                                fontSize: 10,
                                color: AndazColors.muted,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              p.price,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            TextButton(
                              onPressed: () => _move(context, [p]),
                              child: const Text(
                                'Move to cart',
                                style: TextStyle(fontSize: 11),
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Remove from favourites',
                        onPressed: () => store.toggleFavourite(p.id),
                        icon: const Icon(
                          Icons.favorite,
                          color: AndazColors.bronze,
                          size: 20,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (store.favourites.isNotEmpty)
              ElevatedButton(
                onPressed: () => _move(context, List.of(store.favourites)),
                child: const Text('Move all to cart'),
              ),
            const SizedBox(height: 18),
            const Text(
              'Favorites are kept for this session session.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 10, color: AndazColors.muted),
            ),
          ],
        ),
      ),
    ),
  );
}
