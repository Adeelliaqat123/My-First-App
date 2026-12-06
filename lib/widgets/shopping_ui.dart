import 'package:flutter/material.dart';

import '../data/demo_store.dart';
import '../screens/product_details_screen.dart';
import 'brand_ui.dart';
import 'product_card.dart';

void openScreen(BuildContext context, Widget screen) =>
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));

class ProductGrid extends StatelessWidget {
  const ProductGrid({super.key, required this.products, required this.store});
  final List<DemoProduct> products;
  final DemoStore store;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final columns = (constraints.maxWidth / 180).floor().clamp(2, 5);
      final width = (constraints.maxWidth - 14 * (columns - 1)) / columns;
      return Wrap(
        spacing: 14,
        runSpacing: 22,
        children: products
            .map(
              (product) => SizedBox(
                width: width,
                child: ProductCard(
                  name: product.name,
                  price: product.price,
                  icon: Icons.checkroom,
                  imageAsset: product.image,
                  tag: product.tag,
                  isFavourite: store.isFavourite(product.id),
                  onFavourite: () => store.toggleFavourite(product.id),
                  onTap: () => openScreen(
                    context,
                    ProductDetailsScreen(product: product, store: store),
                  ),
                ),
              ),
            )
            .toList(),
      );
    },
  );
}

class EmptyShoppingState extends StatelessWidget {
  const EmptyShoppingState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.action,
    this.onAction,
  });
  final IconData icon;
  final String title, message;
  final String? action;
  final VoidCallback? onAction;
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 38),
    decoration: BoxDecoration(
      color: context.andazSurface,
      borderRadius: BorderRadius.circular(24),
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        CircleAvatar(
          radius: 35,
          backgroundColor: context.isDarkMode
              ? AndazDarkColors.background
              : const Color(0xFFF3EEE5),
          child: Icon(icon, size: 30, color: AndazColors.bronze),
        ),
        const SizedBox(height: 22),
        EditorialHeading(title, size: 30),
        const SizedBox(height: 12),
        Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: AndazColors.muted,
            height: 1.7,
            fontSize: 13,
          ),
        ),
        if (action != null) ...[
          const SizedBox(height: 24),
          ElevatedButton(onPressed: onAction, child: Text(action!)),
        ],
      ],
    ),
  );
}

class QuantityPicker extends StatelessWidget {
  const QuantityPicker({
    super.key,
    required this.quantity,
    required this.onMinus,
    required this.onPlus,
  });
  final int quantity;
  final VoidCallback? onMinus, onPlus;
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      border: Border.all(color: AndazColors.line),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: 'Decrease quantity',
          onPressed: onMinus,
          icon: const Icon(Icons.remove, size: 17),
        ),
        Text(
          '$quantity',
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
        ),
        IconButton(
          tooltip: 'Increase quantity',
          onPressed: onPlus,
          icon: const Icon(Icons.add, size: 17),
        ),
      ],
    ),
  );
}

class ShoppingBody extends StatelessWidget {
  const ShoppingBody({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => SafeArea(
    child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(22, 14, 22, 28),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 960),
          child: SizedBox(width: double.infinity, child: child),
        ),
      ),
    ),
  );
}

class CatalogStatus extends StatelessWidget {
  const CatalogStatus({super.key, required this.store});
  final DemoStore store;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 24),
    child: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (store.catalogLoading)
            const CircularProgressIndicator()
          else ...[
            Text(
              store.catalogError ?? 'No products available yet.',
              textAlign: TextAlign.center,
            ),
            if (store.catalogError != null)
              TextButton(
                onPressed: store.reloadCatalog,
                child: const Text('Retry'),
              ),
          ],
        ],
      ),
    ),
  );
}

class ShoppingSyncStatus extends StatelessWidget {
  const ShoppingSyncStatus({super.key, required this.store});
  final DemoStore store;
  @override
  Widget build(BuildContext context) {
    if (!store.shoppingConnected) return const SizedBox.shrink();
    final message = !store.shoppingReady
        ? 'Loading saved items...'
        : store.shoppingError ??
              (store.shoppingPending || store.shoppingSyncing
                  ? 'Saving your items...'
                  : store.shoppingChecking
                  ? 'Checking your saved items...'
                  : null);
    if (message == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        children: [
          const Icon(
            Icons.cloud_sync_outlined,
            size: 18,
            color: AndazColors.bronze,
          ),
          const SizedBox(width: 8),
          Expanded(child: Text(message, style: const TextStyle(fontSize: 11))),
          if (store.shoppingError != null)
            TextButton(
              onPressed: store.retryShopping,
              child: const Text('Retry'),
            ),
        ],
      ),
    );
  }
}
