import 'package:flutter/material.dart';

import '../data/demo_store.dart';
import '../widgets/brand_ui.dart';
import '../widgets/reference_ui.dart';
import '../widgets/shopping_ui.dart';
import '../widgets/customer_navigation.dart';
import 'cart_screen.dart';
import 'filter_sort_screen.dart';

class ShopScreen extends StatefulWidget {
  const ShopScreen({
    super.key,
    required this.store,
    this.initialCategory = 'All',
    this.productIds,
    this.collectionTitle,
  });
  final DemoStore store;
  final String initialCategory;
  final Set<String>? productIds;
  final String? collectionTitle;
  @override
  State<ShopScreen> createState() => _ShopScreenState();
}

class _ShopScreenState extends State<ShopScreen> {
  final _search = TextEditingController();
  late CatalogFilter _filter = CatalogFilter(category: widget.initialCategory);
  late bool _collectionOnly = widget.productIds != null;
  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<DemoProduct> get _searched => widget.store.products
      .where(
        (p) =>
            (!_collectionOnly || widget.productIds!.contains(p.id)) &&
            p.name.toLowerCase().contains(_search.text.trim().toLowerCase()),
      )
      .toList();
  Future<void> _filters() async {
    final result = await showModalBottomSheet<CatalogFilter>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.andazBackground,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => FilterSortScreen(initial: _filter, products: _searched),
    );
    if (result != null && mounted) setState(() => _filter = result);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.store,
    builder: (context, _) {
      final products = _searched.where(_filter.accepts).toList();
      if (_filter.sort == 'Price: low to high') {
        products.sort((a, b) => a.amount.compareTo(b.amount));
      }
      if (_filter.sort == 'Price: high to low') {
        products.sort((a, b) => b.amount.compareTo(a.amount));
      }
      if (_filter.sort == 'Newest') {
        products.sort(
          (a, b) => (b.tag == 'NEW' ? 1 : 0).compareTo(a.tag == 'NEW' ? 1 : 0),
        );
      }
      return Scaffold(
        appBar: referenceAppBar(
          'Shop',
          actions: [
            IconButton(
              tooltip: 'Shopping bag',
              onPressed: () =>
                  openScreen(context, CartScreen(store: widget.store)),
              icon: const Icon(Icons.shopping_bag_outlined),
            ),
          ],
        ),
        bottomNavigationBar: CustomerNavigation(store: widget.store, index: 1),
        body: ShoppingBody(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: _search,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: 'Search products',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _search.text.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Clear search',
                          onPressed: () => setState(_search.clear),
                          icon: const Icon(Icons.close),
                        ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _filters,
                      icon: const Icon(Icons.tune, size: 18),
                      label: Text(
                        'Filters${_filter.count == 0 ? '' : ' (${_filter.count})'}',
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: PopupMenuButton<String>(
                      tooltip: 'Sort products',
                      initialValue: _filter.sort,
                      onSelected: (v) => setState(
                        () => _filter = CatalogFilter(
                          category: _filter.category,
                          range: _filter.range,
                          size: _filter.size,
                          sort: v,
                        ),
                      ),
                      itemBuilder: (_) =>
                          ['Newest', 'Price: low to high', 'Price: high to low']
                              .map(
                                (v) => PopupMenuItem(value: v, child: Text(v)),
                              )
                              .toList(),
                      child: Container(
                        padding: const EdgeInsets.all(13),
                        decoration: BoxDecoration(
                          border: Border.all(color: AndazColors.muted),
                          borderRadius: BorderRadius.circular(30),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.swap_vert, size: 18),
                            SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                _filter.sort == 'Newest'
                                    ? 'Newest'
                                    : _filter.sort == 'Price: low to high'
                                    ? 'Low to high'
                                    : 'High to low',
                                style: TextStyle(fontSize: 12),
                              ),
                            ),
                            Icon(Icons.expand_more, size: 18),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              if (_collectionOnly)
                ActionChip(
                  label: Text(widget.collectionTitle ?? 'Collection'),
                  onPressed: () => setState(() => _collectionOnly = false),
                ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                children: [
                  if (_filter.category != 'All')
                    InputChip(
                      label: Text(_filter.category),
                      onDeleted: () => setState(
                        () => _filter = CatalogFilter(
                          sort: _filter.sort,
                          range: _filter.range,
                          size: _filter.size,
                        ),
                      ),
                    ),
                  if (_filter.range.start != 0 || _filter.range.end != 15000)
                    InputChip(
                      label: Text(
                        '${formatPrice(_filter.range.start.round())} – ${_filter.range.end == 15000 ? 'No limit' : formatPrice(_filter.range.end.round())}',
                      ),
                      onDeleted: () => setState(
                        () => _filter = CatalogFilter(
                          category: _filter.category,
                          sort: _filter.sort,
                          size: _filter.size,
                        ),
                      ),
                    ),
                  if (_filter.size != null)
                    InputChip(
                      label: Text(_filter.size!),
                      onDeleted: () => setState(
                        () => _filter = CatalogFilter(
                          category: _filter.category,
                          sort: _filter.sort,
                          range: _filter.range,
                        ),
                      ),
                    ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 14),
                child: Text(
                  '${products.length} products',
                  style: const TextStyle(
                    color: AndazColors.muted,
                    fontSize: 12,
                  ),
                ),
              ),
              if (widget.store.catalogLoading ||
                  widget.store.catalogError != null)
                CatalogStatus(store: widget.store)
              else if (products.isEmpty)
                const EmptyShoppingState(
                  icon: Icons.search_off,
                  title: 'No matching styles',
                  message: 'Try another search or reset your filters.',
                )
              else
                ProductGrid(products: products, store: widget.store),
            ],
          ),
        ),
      );
    },
  );
}
