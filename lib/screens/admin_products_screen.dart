import '../services/product_image_cleanup.dart';
import '../services/product_repository.dart';

import 'package:flutter/material.dart';

import '../data/demo_store.dart';
import '../widgets/brand_ui.dart';
import '../widgets/reference_ui.dart';
import '../widgets/shopping_ui.dart';
import '../widgets/admin_navigation.dart';
import 'admin_product_editor_screen.dart';

class AdminProductsScreen extends StatefulWidget {
  const AdminProductsScreen({super.key, required this.store});
  final DemoStore store;
  @override
  State<AdminProductsScreen> createState() => _AdminProductsScreenState();
}

class _AdminProductsScreenState extends State<AdminProductsScreen> {
  String _search = '', _filter = 'All';
  bool _busy = false;
  Future<void> _delete(DemoProduct p) async {
    if (_busy) return;
    final yes = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Delete product?'),
        content: Text(
          '${p.name} will be removed from the catalog. Historical orders keep their snapshots.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (yes != true || !mounted) return;
    setState(() => _busy = true);
    try {
      await widget.store.deleteProduct(p.id);
      if (mounted) previewMessage(context, 'Product deleted successfully.');
    } on ImageCleanupPending {
      if (mounted) {
        previewMessage(
          context,
          'Product deleted. Image cleanup will retry automatically.',
        );
      }
    } catch (error) {
      if (mounted) previewMessage(context, productErrorMessage(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.store,
    builder: (context, _) {
      final products = widget.store.adminPreviewProducts
          .where(
            (p) =>
                '${p.name} ${p.id}'.toLowerCase().contains(
                  _search.toLowerCase(),
                ) &&
                (_filter != 'Low stock' || p.stock < 5) &&
                (_filter != 'Hidden' ||
                    widget.store.hiddenPreviewProducts.contains(p.id)),
          )
          .toList();
      return Scaffold(
        appBar: referenceAppBar(
          'Products',
          actions: const [
            Padding(
              padding: EdgeInsets.only(right: 16),
              child: Center(child: AdminPreviewLabel()),
            ),
          ],
        ),
        bottomNavigationBar: AdminNavigation(store: widget.store, index: 1),
        floatingActionButton: FloatingActionButton.extended(
          backgroundColor: AndazColors.ink,
          foregroundColor: Colors.white,
          onPressed: () => openScreen(
            context,
            AdminProductEditorScreen(store: widget.store),
          ),
          icon: const Icon(Icons.add),
          label: const Text('Add product'),
        ),
        body: ShoppingBody(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '${widget.store.adminPreviewProducts.length} products',
                style: const TextStyle(fontSize: 11, color: AndazColors.muted),
              ),
              if (widget.store.pendingImageCleanup > 0) ...[
                const SizedBox(height: 12),
                Text(
                  '${widget.store.pendingImageCleanup} image update(s) pending. Retrying automatically.',
                  style: const TextStyle(fontSize: 12),
                ),
                if (widget.store.imageCleanupIssue != null)
                  Text(
                    widget.store.imageCleanupIssue!,
                    style: const TextStyle(fontSize: 12),
                  ),
              ],
              const SizedBox(height: 16),
              TextField(
                onChanged: (v) => setState(() => _search = v),
                decoration: const InputDecoration(
                  hintText: 'Search by name or product ID',
                  prefixIcon: Icon(Icons.search),
                ),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 10,
                children: ['All', 'Low stock', 'Hidden']
                    .map(
                      (s) => ChoiceChip(
                        label: Text(s, style: const TextStyle(fontSize: 11)),
                        selected: _filter == s,
                        onSelected: (_) => setState(() => _filter = s),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 20),
              if (widget.store.catalogLoading ||
                  widget.store.catalogError != null)
                CatalogStatus(store: widget.store),
              if (!widget.store.catalogLoading &&
                  widget.store.catalogError == null &&
                  products.isEmpty)
                const EmptyShoppingState(
                  icon: Icons.inventory_2_outlined,
                  title: 'No products here',
                  message: 'Try another search or add a product.',
                ),
              ...products.map(
                (p) => Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: ReferencePanel(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: SizedBox(
                            width: 62,
                            height: 86,
                            child: FashionImage(p.image),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                p.name,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 5),
                              Text(
                                'ID: ${p.id}',
                                style: const TextStyle(
                                  fontSize: 9,
                                  color: AndazColors.muted,
                                ),
                              ),
                              const SizedBox(height: 7),
                              Text(
                                '${p.price} | Qty ${p.stock}',
                                style: const TextStyle(fontSize: 10),
                              ),
                              if (widget.store.hiddenPreviewProducts.contains(
                                p.id,
                              ))
                                const Text(
                                  'Hidden',
                                  style: TextStyle(
                                    fontSize: 9,
                                    color: AndazColors.bronze,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        Column(
                          children: [
                            IconButton(
                              tooltip: 'Edit product',
                              onPressed: () => openScreen(
                                context,
                                AdminProductEditorScreen(
                                  store: widget.store,
                                  product: p,
                                ),
                              ),
                              icon: const Icon(Icons.edit_outlined, size: 18),
                            ),
                            IconButton(
                              tooltip: 'Delete product',
                              onPressed: _busy ? null : () => _delete(p),
                              icon: const Icon(Icons.delete_outline, size: 18),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 80),
            ],
          ),
        ),
      );
    },
  );
}
