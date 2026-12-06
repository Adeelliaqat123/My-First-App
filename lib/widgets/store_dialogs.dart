import 'package:flutter/material.dart';

import '../data/demo_store.dart';
import '../data/demo_order.dart';
import '../data/demo_extras.dart';
import 'brand_ui.dart';
import 'order_ui.dart';

/// Supporting actions stay in dialogs, rather than adding routes beyond the ZIP.
Future<void> showStoreInfo(
  BuildContext context,
  String title,
  String message,
) => showDialog<void>(
  context: context,
  builder: (c) => AlertDialog(
    title: EditorialHeading(title, size: 28),
    content: SingleChildScrollView(
      child: Text(message, style: const TextStyle(fontSize: 13, height: 1.8)),
    ),
    actions: [
      TextButton(onPressed: () => Navigator.pop(c), child: const Text('Close')),
    ],
  ),
);
Future<void> showOrderSummary(
  BuildContext context,
  DemoOrder order,
) => showDialog<void>(
  context: context,
  builder: (c) => AlertDialog(
    title: Text(order.id),
    content: SizedBox(
      width: 400,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ...order.items.map((i) => OrderItemRow(item: i)),
            OrderTotals(subtotal: order.subtotal, shipping: order.shippingFee),
            const SizedBox(height: 12),
            Text(
              '${order.delivery.name}\n${order.delivery.formatted}',
              style: const TextStyle(fontSize: 12, height: 1.8),
            ),
            const SizedBox(height: 12),
            const Text(
              'Order · No payment or shipment is created.',
              style: TextStyle(fontSize: 10, color: AndazColors.muted),
            ),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(onPressed: () => Navigator.pop(c), child: const Text('Close')),
    ],
  ),
);
Future<void> showProductPhoto(BuildContext context, DemoProduct p) =>
    showDialog<void>(
      context: context,
      // Full-screen viewer; works for bundled and uploaded (cached) photos.
      builder: (c) => Dialog.fullscreen(
        backgroundColor: Colors.black,
        child: SafeArea(
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: IconButton(
                  tooltip: 'Close photo',
                  color: Colors.white,
                  onPressed: () => Navigator.pop(c),
                  icon: const Icon(Icons.close),
                ),
              ),
              Expanded(
                child: InteractiveViewer(
                  minScale: 1,
                  maxScale: 4,
                  child: FashionImage(p.image, fit: BoxFit.contain),
                ),
              ),
              const Padding(
                padding: EdgeInsets.all(14),
                child: Text(
                  'Pinch to zoom · Tap × to close',
                  style: TextStyle(fontSize: 11, color: Colors.white70),
                ),
              ),
            ],
          ),
        ),
      ),
    );
Future<void> showSizeGuide(
  BuildContext context,
  DemoProduct p,
) => showStoreInfo(
  context,
  'Size guide',
  '${p.category == 'Kids' ? 'Kids sizes represent age ranges.' : 'Choose from XS, S, M, L and XL.'}\n\nAvailable sizes: ${p.sizes.join(', ')}\n\nIllustrative sample sizing only. Measurements and fit must be confirmed with the supplier before a real purchase.',
);
Future<void> showVerificationHistory(BuildContext context, DemoStore store) =>
    showDialog<void>(
      context: context,
      builder: (c) => AlertDialog(
        title: const EditorialHeading('Verification history', size: 28),
        content: SizedBox(
          width: 400,
          height: 320,
          child: ListenableBuilder(
            listenable: store,
            builder: (_, _) => store.verificationHistory.isEmpty
                ? const Center(child: Text('No verification history yet.'))
                : ListView(
                    children: store.verificationHistory
                        .map(
                          (v) => ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(
                              v.code,
                              style: const TextStyle(fontSize: 11),
                            ),
                            subtitle: Text(
                              verificationLabel(v.status),
                              style: const TextStyle(fontSize: 10),
                            ),
                          ),
                        )
                        .toList(),
                  ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: store.clearVerificationHistory,
            child: const Text('Clear history'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: const Text('Close'),
          ),
        ],
      ),
    );

Future<DemoDeliveryAddress?> showSavedAddresses(
  BuildContext context,
  DemoStore store, {
  bool selectMode = false,
}) => showDialog<DemoDeliveryAddress>(
  context: context,
  builder: (c) => AlertDialog(
    title: const EditorialHeading('Saved addresses', size: 28),
    content: SizedBox(
      width: 400,
      height: 360,
      child: ListenableBuilder(
        listenable: store,
        builder: (_, _) => store.savedAddresses.isEmpty
            ? const Center(
                child: Text(
                  'No saved addresses yet. Add an address below.',
                  textAlign: TextAlign.center,
                ),
              )
            : ListView(
                children: store.savedAddresses
                    .map(
                      (entry) => Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(
                              '${entry.label}${store.defaultAddressId == entry.id ? ' · Default' : ''}',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            subtitle: Text(
                              '${entry.delivery.name}\n${entry.delivery.formatted}',
                              style: const TextStyle(fontSize: 11, height: 1.7),
                            ),
                            onTap: selectMode
                                ? () => Navigator.pop(c, entry.delivery)
                                : () => _editAddress(c, store, entry),
                            trailing: selectMode
                                ? const Icon(Icons.chevron_right)
                                : IconButton(
                                    tooltip: 'Edit address',
                                    onPressed: () =>
                                        _editAddress(c, store, entry),
                                    icon: const Icon(
                                      Icons.edit_outlined,
                                      size: 19,
                                    ),
                                  ),
                          ),
                          Wrap(
                            children: [
                              TextButton(
                                onPressed: () =>
                                    store.setDefaultAddress(entry.id),
                                child: const Text(
                                  'Set default',
                                  style: TextStyle(fontSize: 10),
                                ),
                              ),
                              TextButton(
                                onPressed: () => store.deleteAddress(entry.id),
                                child: const Text(
                                  'Delete',
                                  style: TextStyle(fontSize: 10),
                                ),
                              ),
                            ],
                          ),
                          const Divider(),
                        ],
                      ),
                    )
                    .toList(),
              ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => _editAddress(c, store, null),
        child: const Text('Add address'),
      ),
      TextButton(onPressed: () => Navigator.pop(c), child: const Text('Close')),
    ],
  ),
);
Future<void> _editAddress(
  BuildContext context,
  DemoStore store,
  SavedDemoAddress? entry,
) async {
  final old = entry?.delivery;
  final controllers = [
    TextEditingController(text: old?.name ?? store.displayName),
    TextEditingController(text: old?.email ?? store.email),
    TextEditingController(text: old?.phone ?? store.phone),
    TextEditingController(text: old?.line ?? ''),
    TextEditingController(text: old?.city ?? ''),
    TextEditingController(text: old?.province ?? 'Punjab'),
    TextEditingController(text: old?.postalCode ?? ''),
  ];
  final form = GlobalKey<FormState>();
  await showDialog<void>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(entry == null ? 'Add address' : 'Edit address'),
      content: SizedBox(
        width: 400,
        child: SingleChildScrollView(
          child: Form(
            key: form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: List.generate(
                7,
                (i) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: TextFormField(
                    controller: controllers[i],
                    keyboardType: i == 1
                        ? TextInputType.emailAddress
                        : i == 2
                        ? TextInputType.phone
                        : TextInputType.text,
                    decoration: InputDecoration(
                      labelText: [
                        'Recipient name',
                        'Email address',
                        'Mobile number',
                        'Street address',
                        'City',
                        'Province',
                        'Postal code (optional)',
                      ][i],
                    ),
                    validator: (v) {
                      final value = v?.trim() ?? '';
                      if (i == 6) {
                        return value.isEmpty ||
                                RegExp(r'^\d{5}$').hasMatch(value)
                            ? null
                            : 'Use 5 digits';
                      }
                      if (value.isEmpty) return 'Required';
                      if (i == 1 &&
                          !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$')
                              .hasMatch(value)) {
                        return 'Enter a valid email';
                      }
                      if (i == 2 &&
                          !RegExp(r'^(?:\+92|0)3\d{9}$').hasMatch(
                            value.replaceAll(RegExp(r'[\s()-]'), ''),
                          )) {
                        return 'Use 03XXXXXXXXX';
                      }
                      if (i == 3 && value.length < 5) {
                        return 'Enter a complete street address';
                      }
                      return null;
                    },
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(c),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () {
            if (!form.currentState!.validate()) return;
            final v = controllers.map((c) => c.text.trim()).toList();
            store.saveAddress(
              DemoDeliveryAddress(
                name: v[0],
                email: v[1],
                phone: v[2],
                line: v[3],
                city: v[4],
                province: v[5],
                postalCode: v[6],
              ),
              id: entry?.id,
              label: entry?.label ?? 'Home',
              makeDefault: entry == null && store.savedAddresses.isEmpty,
            );
            Navigator.pop(c);
          },
          child: const Text('Save'),
        ),
      ],
    ),
  );
  await Future<void>.delayed(const Duration(milliseconds: 300));
  for (final controller in controllers) {
    controller.dispose();
  }
}
