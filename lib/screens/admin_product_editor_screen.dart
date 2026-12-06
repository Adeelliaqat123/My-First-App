import '../services/product_image_cleanup.dart';
import '../services/product_photo_service.dart';
import '../services/product_repository.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../utils/qr_codes.dart';

import '../data/demo_store.dart';
import '../widgets/brand_ui.dart';
import '../widgets/reference_ui.dart';
import '../widgets/shopping_ui.dart';
import '../widgets/admin_navigation.dart';

class AdminProductEditorScreen extends StatefulWidget {
  const AdminProductEditorScreen({
    super.key,
    required this.store,
    this.product,
    this.photoService,
  });
  final DemoStore store;
  final DemoProduct? product;
  final ProductPhotoService? photoService;
  @override
  State<AdminProductEditorScreen> createState() =>
      _AdminProductEditorScreenState();
}

class _AdminProductEditorScreenState extends State<AdminProductEditorScreen> {
  final _form = GlobalKey<FormState>();
  bool _busy = false;
  ProductPhoto? _pendingPhoto;
  String? _uploadedPhotoUrl;
  late final _photos = widget.photoService ?? ProductPhotoService();
  Future<void> _chooseGallery() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final photo = await _photos.choose();
      if (photo != null && mounted) {
        setState(() {
          _pendingPhoto = photo;
          _uploadedPhotoUrl = null;
        });
      }
    } on PhotoFailure catch (error) {
      if (mounted) previewMessage(context, error.message);
    } catch (_) {
      if (mounted) {
        previewMessage(
          context,
          'Unable to open this image. Check photo access and try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  late final String _productId =
      widget.product?.id ?? widget.store.newProductId();
  late final _name = TextEditingController(text: widget.product?.name ?? ''),
      _price = TextEditingController(
        text: widget.product?.amount.toString() ?? '',
      ),
      _stock = TextEditingController(
        text: widget.product?.stock.toString() ?? '8',
      ),
      _description = TextEditingController(
        text: widget.product?.description ?? '',
      ),
      _color = TextEditingController(text: widget.product?.color ?? 'Ivory');
  late String _category = widget.product?.category ?? 'Women';
  late String? _image = widget.product?.image;
  late Set<String> _sizes = (widget.product?.sizes ?? ['S', 'M', 'L']).toSet();
  late bool _hidden =
      widget.product != null &&
      widget.store.hiddenPreviewProducts.contains(widget.product!.id);
  @override
  void dispose() {
    for (final c in [_name, _price, _stock, _description, _color]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy) return;
    if (!_form.currentState!.validate()) return;
    if ((_image == null && _pendingPhoto == null) || _sizes.isEmpty) {
      previewMessage(context, 'Choose a product photo and at least one size.');
      return;
    }
    setState(() => _busy = true);
    try {
      if (_pendingPhoto != null && _uploadedPhotoUrl == null) {
        _uploadedPhotoUrl = await _photos.upload(_pendingPhoto!);
      }
      await widget.store.saveProduct(
        DemoProduct(
          _productId,
          _name.text.trim(),
          int.parse(_price.text),
          _category,
          _uploadedPhotoUrl ?? _image!,
          widget.product?.tag ?? 'NEW',
          _color.text.trim(),
          _description.text.trim(),
          stockQuantity: int.parse(_stock.text),
          customSizes: List.unmodifiable(_sizes),
        ),
        hidden: _hidden,
        create: widget.product == null,
      );
      if (!mounted) return;
      previewMessage(context, 'Product saved successfully.');
      Navigator.pop(context);
    } on ImageCleanupPending {
      if (mounted) {
        previewMessage(
          context,
          'Product details saved. Previous photo cleanup will retry automatically.',
        );
        Navigator.pop(context);
      }
    } on PhotoFailure catch (error) {
      if (mounted) previewMessage(context, error.message);
    } catch (error) {
      if (mounted) {
        previewMessage(
          context,
          _pendingPhoto != null && _uploadedPhotoUrl == null
              ? 'Image upload failed. Check your connection and upload permissions, then try again.'
              : productErrorMessage(error),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete() async {
    if (_busy) return;
    final result = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Delete product?'),
        content: const Text(
          'This removes the product from the catalog. Historical orders remain unchanged.',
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
    if (result == true && mounted) {
      setState(() => _busy = true);
      try {
        await widget.store.deleteProduct(widget.product!.id);
        if (mounted) {
          previewMessage(context, 'Product deleted successfully.');
          Navigator.pop(context);
        }
      } on ImageCleanupPending {
        if (mounted) {
          previewMessage(
            context,
            'Product deleted. Image cleanup will retry automatically.',
          );
          Navigator.pop(context);
        }
      } catch (error) {
        if (mounted) previewMessage(context, productErrorMessage(error));
      } finally {
        if (mounted) setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final sizes = _category == 'Kids'
        ? ['4-5Y', '6-7Y', '8-9Y', '10-11Y']
        : ['XS', 'S', 'M', 'L', 'XL'];
    return PopScope(
      canPop: !_busy,
      child: AbsorbPointer(
        absorbing: _busy,
        child: Scaffold(
          appBar: referenceAppBar(
            widget.product == null ? 'Add product' : 'Edit product',
            actions: const [
              Padding(
                padding: EdgeInsets.only(right: 16),
                child: Center(child: AdminPreviewLabel()),
              ),
            ],
          ),
          bottomNavigationBar: ReferenceFooter(
            child: Row(
              children: [
                if (widget.product != null) ...[
                  OutlinedButton(
                    onPressed: _delete,
                    child: const Icon(Icons.delete_outline),
                  ),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  child: ElevatedButton(
                    onPressed: _save,
                    child: Text(_busy ? 'Please wait...' : 'Save product'),
                  ),
                ),
              ],
            ),
          ),
          body: ShoppingBody(
            child: Form(
              key: _form,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Expanded(child: ReferenceLabel('Product photos')),
                      Text(
                        '${_image == null && _pendingPhoto == null ? 0 : 1} of 1 | Selected photo',
                        style: const TextStyle(
                          fontSize: 10,
                          color: AndazColors.muted,
                        ),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      if (_image != null || _pendingPhoto != null)
                        SizedBox(
                          width: 130,
                          height: 145,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(14),
                                child: _pendingPhoto == null
                                    ? FashionImage(_image!)
                                    : Image.memory(
                                        _pendingPhoto!.bytes,
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, error, stack) =>
                                            const Center(
                                              child: Icon(
                                                Icons.broken_image_outlined,
                                              ),
                                            ),
                                      ),
                              ),
                              Positioned(
                                top: 3,
                                right: 3,
                                child: IconButton.filledTonal(
                                  tooltip: 'Remove photo',
                                  onPressed: () =>
                                      setState(() => _image = null),
                                  icon: const Icon(Icons.close, size: 15),
                                ),
                              ),
                              const Positioned(
                                bottom: 8,
                                left: 8,
                                child: Chip(
                                  label: Text(
                                    'Cover',
                                    style: TextStyle(fontSize: 9),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: OutlinedButton(
                          onPressed: _chooseGallery,
                          child: const Padding(
                            padding: EdgeInsets.symmetric(vertical: 30),
                            child: Column(
                              children: [
                                Icon(Icons.add_photo_alternate_outlined),
                                SizedBox(height: 8),
                                Text(
                                  'Choose from gallery',
                                  style: TextStyle(fontSize: 11),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const ReferenceLabel('Product name'),
                  TextFormField(
                    controller: _name,
                    decoration: const InputDecoration(hintText: 'Product name'),
                    validator: (v) => (v?.trim().length ?? 0) < 3
                        ? 'Enter a product name'
                        : null,
                  ),
                  const SizedBox(height: 18),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: _category,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Category',
                          ),
                          items: ['Women', 'Men', 'Kids']
                              .map(
                                (v) =>
                                    DropdownMenuItem(value: v, child: Text(v)),
                              )
                              .toList(),
                          onChanged: (v) => setState(() {
                            _category = v!;
                            _sizes =
                                (_category == 'Kids'
                                        ? ['6-7Y']
                                        : ['S', 'M', 'L'])
                                    .toSet();
                          }),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          controller: _price,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          decoration: const InputDecoration(
                            labelText: 'Price (PKR)',
                          ),
                          validator: (v) => (int.tryParse(v ?? '') ?? 0) > 0
                              ? null
                              : 'Enter a valid price',
                        ),
                      ),
                    ],
                  ),
                  const ReferenceLabel('Stock quantity'),
                  TextFormField(
                    controller: _stock,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: const InputDecoration(
                      hintText: 'Available units',
                    ),
                    validator: (v) =>
                        int.tryParse(v ?? '') != null && int.parse(v!) >= 0
                        ? null
                        : 'Enter stock quantity',
                  ),
                  const ReferenceLabel('Available sizes'),
                  Wrap(
                    spacing: 8,
                    children: sizes
                        .map(
                          (s) => FilterChip(
                            label: Text(s),
                            selected: _sizes.contains(s),
                            onSelected: (v) => setState(() {
                              if (v) {
                                _sizes.add(s);
                              } else {
                                _sizes.remove(s);
                              }
                            }),
                          ),
                        )
                        .toList(),
                  ),
                  const ReferenceLabel('Color name'),
                  TextFormField(
                    controller: _color,
                    decoration: const InputDecoration(hintText: 'Color'),
                    validator: (v) => v == null || v.trim().isEmpty
                        ? 'Enter a color name'
                        : null,
                  ),
                  const ReferenceLabel('Description'),
                  TextFormField(
                    controller: _description,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      hintText: 'Describe the garment',
                    ),
                    validator: (v) => (v?.trim().length ?? 0) < 10
                        ? 'Use at least 10 characters'
                        : null,
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text(
                      'Hide from customer catalog',
                      style: TextStyle(fontSize: 12),
                    ),
                    value: _hidden,
                    onChanged: (v) => setState(() => _hidden = v),
                  ),
                  ReferencePanel(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'QR identifier',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          widget.product?.id ?? 'Assigned when saved',
                          style: const TextStyle(
                            fontSize: 11,
                            color: AndazColors.muted,
                          ),
                        ),
                        if (widget.product != null) ...[
                          const SizedBox(height: 14),
                          Center(
                            child: Container(
                              // QR codes need a light background to scan.
                              color: Colors.white,
                              padding: const EdgeInsets.all(10),
                              child: QrImageView(
                                data: productQrPayload(widget.product!.id),
                                size: 170,
                                backgroundColor: Colors.white,
                                semanticsLabel:
                                    'QR tag for ${widget.product!.name}',
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: 10),
                        const Text(
                          'Print this tag and attach it to the garment. Scanning it in the Verify tab checks the product against the live ANDAZ catalog.',
                          style: TextStyle(
                            fontSize: 10,
                            height: 1.7,
                            color: AndazColors.muted,
                          ),
                        ),
                        TextButton.icon(
                          onPressed: widget.product == null
                              ? null
                              : () async {
                                  await Clipboard.setData(
                                    ClipboardData(
                                      text: productQrPayload(widget.product!.id),
                                    ),
                                  );
                                  if (context.mounted) {
                                    previewMessage(
                                      context,
                                      'Verification code copied.',
                                    );
                                  }
                                },
                          icon: const Icon(Icons.copy, size: 15),
                          label: const Text(
                            'Copy verification code',
                            style: TextStyle(fontSize: 11),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Save requires a connection. Product changes are confirmed after saving to the store.',
                    style: TextStyle(
                      fontSize: 10,
                      height: 1.8,
                      color: AndazColors.muted,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
