import '../widgets/store_dialogs.dart';

import 'package:flutter/material.dart';

import '../data/demo_store.dart';
import '../widgets/brand_ui.dart';
import '../widgets/reference_ui.dart';
import '../widgets/shopping_ui.dart';
import '../widgets/converted_price.dart';
import 'cart_screen.dart';

class ProductDetailsScreen extends StatefulWidget {
  const ProductDetailsScreen({
    super.key,
    required this.product,
    required this.store,
  });
  final DemoProduct product;
  final DemoStore store;
  @override
  State<ProductDetailsScreen> createState() => _ProductDetailsScreenState();
}

class _ProductDetailsScreenState extends State<ProductDetailsScreen> {
  String? _size, _sizeError;
  int _quantity = 1;
  void _add() {
    if (_size == null) {
      setState(() => _sizeError = 'Select your size to continue.');
      return;
    }
    final added = widget.store.addToCart(widget.product, _size!, _quantity);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          added
              ? 'Added to your local bag'
              : 'Only ${widget.product.stock} pieces per style are available in this session.',
        ),
        action: added
            ? SnackBarAction(
                label: 'View bag',
                onPressed: () =>
                    openScreen(context, CartScreen(store: widget.store)),
              )
            : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.store,
    builder: (context, _) {
      final p = widget.product;
      return Scaffold(
        bottomNavigationBar: ReferenceFooter(
          child: Wrap(
            spacing: 14,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              QuantityPicker(
                quantity: _quantity,
                onMinus: _quantity > 1
                    ? () => setState(() => _quantity--)
                    : null,
                onPlus: _quantity < p.stock
                    ? () => setState(() => _quantity++)
                    : null,
              ),
              SizedBox(
                width: 190,
                child: ElevatedButton.icon(
                  onPressed: _add,
                  icon: const Icon(Icons.shopping_bag_outlined, size: 18),
                  label: const Text('Add to bag'),
                ),
              ),
            ],
          ),
        ),
        body: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: MediaQuery.sizeOf(context).height * .44,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    GestureDetector(
                      onTap: () => showProductPhoto(context, p),
                      child: FashionImage(
                        p.image,
                        alignment: Alignment.topCenter,
                      ),
                    ),
                    SafeArea(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Align(
                          alignment: Alignment.topCenter,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              IconButton.filledTonal(
                                tooltip: 'Back',
                                style: IconButton.styleFrom(
                                  backgroundColor: AndazColors.cream,
                                ),
                                onPressed: () => Navigator.maybePop(context),
                                icon: const Icon(Icons.arrow_back),
                              ),
                              IconButton.filledTonal(
                                tooltip: 'Save to favourites',
                                style: IconButton.styleFrom(
                                  backgroundColor: AndazColors.cream,
                                ),
                                onPressed: () =>
                                    widget.store.toggleFavourite(p.id),
                                icon: Icon(
                                  widget.store.isFavourite(p.id)
                                      ? Icons.favorite
                                      : Icons.favorite_border,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      bottom: 15,
                      left: 0,
                      right: 0,
                      child: Center(
                        child: Container(
                          width: 7,
                          height: 7,
                          decoration: const BoxDecoration(
                            color: AndazColors.cream,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            p.category.toUpperCase(),
                            style: const TextStyle(
                              color: AndazColors.muted,
                              letterSpacing: 1.2,
                              fontSize: 10,
                            ),
                          ),
                        ),
                        const Icon(
                          Icons.verified_user_outlined,
                          size: 15,
                          color: AndazColors.bronze,
                        ),
                        const SizedBox(width: 5),
                        const Text(
                          'QR verified tag',
                          style: TextStyle(
                            fontSize: 10,
                            color: AndazColors.bronze,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    EditorialHeading(p.name, size: 34),
                    const SizedBox(height: 12),
                    Text(
                      p.price,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 22,
                      ),
                    ),
                    const SizedBox(height: 4),
                    ConvertedPrice(amount: p.amount),
                    const ReferenceLabel('Color'),
                    Row(
                      children: [
                        Container(
                          width: 30,
                          height: 30,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: AndazColors.cream,
                            border: Border.all(
                              color: AndazColors.bronze,
                              width: 2,
                            ),
                          ),
                          child: const Icon(Icons.check, size: 16),
                        ),
                        const SizedBox(width: 10),
                        Text(p.color, style: const TextStyle(fontSize: 12)),
                      ],
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const ReferenceLabel('Select size'),
                        TextButton(
                          onPressed: () => showSizeGuide(context, p),
                          child: const Text(
                            'Size guide',
                            style: TextStyle(fontSize: 11),
                          ),
                        ),
                      ],
                    ),
                    Wrap(
                      spacing: 9,
                      runSpacing: 8,
                      children: p.sizes
                          .map(
                            (s) => ChoiceChip(
                              label: Text(s),
                              selected: _size == s,
                              onSelected: (_) => setState(() {
                                _size = s;
                                _sizeError = null;
                              }),
                            ),
                          )
                          .toList(),
                    ),
                    if (_sizeError != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                          _sizeError!,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    const SizedBox(height: 22),
                    Text(
                      '${p.stock} pieces available in this session',
                      style: const TextStyle(
                        fontSize: 11,
                        color: AndazColors.bronze,
                      ),
                    ),
                    const Divider(height: 32),
                    const Text(
                      'Description',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      p.description,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AndazColors.muted,
                        height: 1.8,
                      ),
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'Authenticity is not verified by the product image. Use the QR service to explore local records.',
                      style: TextStyle(
                        color: AndazColors.muted,
                        fontSize: 11,
                        height: 1.6,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}
