import '../widgets/store_dialogs.dart';

import 'package:flutter/material.dart';

import '../data/demo_store.dart';
import '../data/demo_extras.dart';
import '../data/demo_order.dart';
import '../widgets/brand_ui.dart';
import '../widgets/reference_ui.dart';
import '../widgets/shopping_ui.dart';
import 'product_details_screen.dart';
import 'qr_scanner_screen.dart';

class VerificationResultScreen extends StatelessWidget {
  const VerificationResultScreen({
    super.key,
    required this.store,
    required this.result,
  });
  final DemoStore store;
  final DemoVerification result;
  @override
  Widget build(BuildContext context) {
    final product = store.products
        .where((p) => p.id == result.productId)
        .firstOrNull;
    final (icon, title, detail) = switch (result.status) {
      DemoVerificationStatus.verified => (
        Icons.verified_user_outlined,
        'Authentic ANDAZ product',
        'This tag matches a product in the official ANDAZ catalog. Check that the garment matches the photo and details below.',
      ),
      DemoVerificationStatus.sampleMatch => (
        Icons.verified_user_outlined,
        'Local record found',
        'This sample code matches a local item. It does not establish product authenticity.',
      ),
      DemoVerificationStatus.invalid => (
        Icons.help_outline,
        'No match found',
        'This code is not an ANDAZ product tag, or the product is not in our catalog. Check that you scanned the ANDAZ tag.',
      ),
      DemoVerificationStatus.revoked => (
        Icons.block_outlined,
        'No longer listed',
        'This tag belongs to a product ANDAZ no longer sells. Do not treat it as a valid authenticity result.',
      ),
      DemoVerificationStatus.unavailable => (
        Icons.cloud_off_outlined,
        'Verification unavailable',
        'The ANDAZ catalog could not be reached. Check your connection and scan again.',
      ),
    };
    return Scaffold(
      appBar: referenceAppBar('Verification result'),
      bottomNavigationBar: ReferenceFooter(
        child: SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: () => Navigator.pushReplacement(
              context,
              MaterialPageRoute<void>(
                builder: (_) => QrScannerScreen(store: store),
              ),
            ),
            icon: const Icon(Icons.qr_code_scanner, size: 18),
            label: const Text('Scan another code'),
          ),
        ),
      ),
      body: ShoppingBody(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(26),
              decoration: BoxDecoration(
                color: AndazColors.gold.withValues(alpha: .12),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AndazColors.gold),
              ),
              child: Column(
                children: [
                  Icon(icon, size: 50, color: AndazColors.bronze),
                  const SizedBox(height: 18),
                  EditorialHeading(title, size: 30),
                  const SizedBox(height: 12),
                  Text(
                    detail,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AndazColors.muted,
                      height: 1.8,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            if (product != null)
              ReferencePanel(
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: SizedBox(
                        width: 65,
                        height: 80,
                        child: FashionImage(product.image),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            product.name,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          TextButton(
                            onPressed: () => openScreen(
                              context,
                              ProductDetailsScreen(
                                product: product,
                                store: store,
                              ),
                            ),
                            child: const Text(
                              'View product',
                              style: TextStyle(fontSize: 11),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            const ReferenceLabel('Product record'),
            ReferencePanel(
              child: Column(
                children: [
                  _row('Product ID', product?.id ?? 'Not available'),
                  _row('Code', result.code),
                  _row('Source', 'Local fixture · Not Firestore'),
                  _row('Checked', orderDate(result.scannedAt)),
                  _row('Status', verificationLabel(result.status)),
                  _row('Blockchain', 'Not connected'),
                ],
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'QR authenticity service only. No trusted backend or blockchain is connected. A QR code alone cannot prove authenticity.',
              style: TextStyle(
                fontSize: 11,
                height: 1.8,
                color: AndazColors.muted,
              ),
            ),
            TextButton(
              onPressed: () => showStoreInfo(
                context,
                'Report an issue',
                'Support is not connected in this application. No message will be sent.',
              ),
              child: const Text('Report an issue · Contact'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _row(String key, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 10),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(
            key,
            style: const TextStyle(fontSize: 11, color: AndazColors.muted),
          ),
        ),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    ),
  );
}
