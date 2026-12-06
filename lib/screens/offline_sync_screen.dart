import 'package:flutter/material.dart';

import '../data/demo_store.dart';
import '../widgets/brand_ui.dart';
import '../widgets/reference_ui.dart';
import '../widgets/shopping_ui.dart';

class OfflineSyncScreen extends StatelessWidget {
  const OfflineSyncScreen({super.key, required this.store});
  final DemoStore store;
  void _retry(BuildContext context) {
    if (store.offlinePreview) {
      previewMessage(
        context,
        'Switch off the offline simulation before clearing this pending queue.',
      );
    } else {
      store.clearPreviewQueue();
      previewMessage(context, 'Queue cleared. No data was uploaded.');
    }
  }

  void _review(BuildContext context) => showModalBottomSheet<void>(
    context: context,
    builder: (c) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const EditorialHeading('Price changes', size: 28),
            const SizedBox(height: 16),
            const Text(
              'A future backend must revalidate current price and stock before checkout. Orders and payments must never be replayed automatically.\n\nThis local view has no server price conflict to resolve.',
              style: TextStyle(fontSize: 13, height: 1.8),
            ),
            const SizedBox(height: 18),
            ElevatedButton(
              onPressed: () => Navigator.pop(c),
              child: const Text('Keep shopping'),
            ),
          ],
        ),
      ),
    ),
  );
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store,
    builder: (context, _) => Scaffold(
      appBar: referenceAppBar('Offline & sync'),
      bottomNavigationBar: ReferenceFooter(
        child: Material(
          color: AndazColors.ink,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => _review(context),
            child: const Padding(
              padding: EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Price conflict simulation',
                      style: TextStyle(color: AndazColors.cream, fontSize: 12),
                    ),
                  ),
                  Text(
                    'Review',
                    style: TextStyle(
                      color: AndazColors.gold,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      body: ShoppingBody(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AndazColors.ink,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  const Icon(Icons.cloud_off_outlined, color: AndazColors.gold),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      store.offlinePreview
                          ? 'Offline simulation · Showing session items'
                          : 'Online simulation · Session items only',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AndazColors.cream,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            const EditorialHeading('Shop', size: 34),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text(
                'Simulate offline',
                style: TextStyle(fontSize: 13),
              ),
              subtitle: const Text(
                'Simulates connectivity during frontend testing.',
                style: TextStyle(fontSize: 10),
              ),
              value: store.offlinePreview,
              onChanged: store.setOfflinePreview,
            ),
            ReferencePanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.sync, color: AndazColors.bronze),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          '${store.pendingPreviewChanges} changes waiting',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AndazColors.cream,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text(
                      'Favorite / cart update\nNo order or payment will be replayed.',
                      style: TextStyle(fontSize: 11, height: 1.8),
                    ),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: store.queuePreviewChange,
                    child: const Text('Queue change'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            ReferencePanel(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.info_outline, color: AndazColors.bronze),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'Sync is simulated\nNo database or sync service is connected.',
                      style: TextStyle(fontSize: 11, height: 1.8),
                    ),
                  ),
                  TextButton(
                    onPressed: () => _retry(context),
                    child: const Text(
                      'Retry sync',
                      style: TextStyle(fontSize: 10),
                    ),
                  ),
                ],
              ),
            ),
            const ReferenceLabel('Available in this session'),
            ProductGrid(
              products: store.products.take(2).toList(),
              store: store,
            ),
            const SizedBox(height: 18),
            const Text(
              'Changes are kept for this session.',
              style: TextStyle(fontSize: 10, color: AndazColors.muted),
            ),
          ],
        ),
      ),
    ),
  );
}
