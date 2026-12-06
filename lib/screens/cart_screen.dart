import 'package:flutter/material.dart';

import '../data/demo_store.dart';
import '../widgets/brand_ui.dart';
import '../widgets/reference_ui.dart';
import '../widgets/shopping_ui.dart';
import '../widgets/converted_price.dart';
import 'product_details_screen.dart';
import 'shop_screen.dart';
import 'checkout_screen.dart';

class CartScreen extends StatelessWidget {
  const CartScreen({super.key, required this.store});
  final DemoStore store;
  Widget _row(String label, int value, {bool bold = false}) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 7),
    child: Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
            ),
          ),
        ),
        Text(
          formatPrice(value),
          style: TextStyle(
            fontSize: bold ? 18 : 13,
            fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ],
    ),
  );
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store,
    builder: (context, _) => Scaffold(
      appBar: referenceAppBar(
        'My cart',
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 20),
            child: Center(
              child: Text(
                '${store.itemCount} items',
                style: const TextStyle(fontSize: 12),
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: store.cart.isEmpty
          ? null
          : ReferenceFooter(
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: !store.shoppingReady || store.shoppingAdjustments
                      ? null
                      : () => openScreen(context, CheckoutScreen(store: store)),
                  icon: const Icon(Icons.lock_outline, size: 18),
                  label: const Text('Review checkout'),
                ),
              ),
            ),
      body: ShoppingBody(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ShoppingSyncStatus(store: store),
            if (store.shoppingAdjustments &&
                !store.catalogLoading &&
                store.catalogError == null) ...[
              const Text(
                'Some saved items have changed or are unavailable. Update your bag before checkout.',
              ),
              TextButton(
                onPressed: store.shoppingCatalogConfirmed
                    ? store.confirmCartUpdates
                    : null,
                child: const Text('Update bag'),
              ),
            ],
            if (store.cart.isEmpty)
              EmptyShoppingState(
                icon: Icons.shopping_bag_outlined,
                title: 'Room for something lovely',
                message:
                    'Your bag is empty. Discover a style that feels like you.',
                action: 'Start exploring',
                onAction: () => openScreen(context, ShopScreen(store: store)),
              ),
            ...store.cart.map(
              (item) => Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        GestureDetector(
                          onTap: () => openScreen(
                            context,
                            ProductDetailsScreen(
                              product: item.product,
                              store: store,
                            ),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: SizedBox(
                              width: 82,
                              height: 112,
                              child: FashionImage(item.product.image),
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: Text(
                                      item.product.name,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'Remove item',
                                    onPressed: () =>
                                        store.removeFromCart(item.key),
                                    icon: const Icon(
                                      Icons.delete_outline,
                                      size: 19,
                                    ),
                                  ),
                                ],
                              ),
                              Text(
                                '${item.product.color} · Size ${item.size}',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: AndazColors.muted,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Text(
                                    formatPrice(item.total),
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  QuantityPicker(
                                    quantity: item.quantity,
                                    onMinus: item.quantity > 1
                                        ? () => store.changeQuantity(
                                            item.key,
                                            item.quantity - 1,
                                          )
                                        : null,
                                    onPlus: store.canIncrease(item)
                                        ? () => store.changeQuantity(
                                            item.key,
                                            item.quantity + 1,
                                          )
                                        : null,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Divider(),
                ],
              ),
            ),
            if (store.cart.isNotEmpty) ...[
              const SizedBox(height: 18),
              Row(
                children: [
                  const Expanded(
                    child: TextField(
                      decoration: InputDecoration(hintText: 'Promo code'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  OutlinedButton(
                    onPressed: () => previewMessage(
                      context,
                      'Promotions are not connected in this application. No discount was applied.',
                    ),
                    child: const Text('Apply'),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              ReferencePanel(
                child: Column(
                  children: [
                    _row('Subtotal', store.subtotal),
                    _row('Shipping', store.shipping),
                    const Divider(height: 26),
                    _row('Total', store.total, bold: true),
                    Align(
                      alignment: Alignment.centerRight,
                      child: ConvertedPrice(amount: store.total),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Free delivery from Rs 10,000.\nShopping bag · Saved to your account, even offline.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 10,
                  color: AndazColors.muted,
                  height: 1.8,
                ),
              ),
            ],
          ],
        ),
      ),
    ),
  );
}
