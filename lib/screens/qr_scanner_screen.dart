import '../widgets/store_dialogs.dart';

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../data/demo_store.dart';
import '../utils/app_features.dart';
import '../widgets/brand_ui.dart';
import '../widgets/reference_ui.dart';
import '../widgets/shopping_ui.dart';
import 'verification_result_screen.dart';

class QrScannerScreen extends StatefulWidget {
  const QrScannerScreen({super.key, required this.store});
  final DemoStore store;
  @override
  State<QrScannerScreen> createState() => _QrScannerScreenState();
}

class _QrScannerScreenState extends State<QrScannerScreen> {
  // Only created on real devices; tests and previews show the frame only.
  final MobileScannerController? _camera = AppFeatures.liveServices
      ? MobileScannerController(
          formats: const [BarcodeFormat.qrCode],
          detectionSpeed: DetectionSpeed.noDuplicates,
        )
      : null;
  bool _opening = false;
  bool _torch = false;

  @override
  void dispose() {
    unawaited(_camera?.dispose());
    super.dispose();
  }

  /// Pauses the camera while a result is open, then resumes scanning.
  Future<void> _preview(String code) async {
    if (_opening) return;
    _opening = true;
    final camera = _camera;
    try {
      if (camera != null) await camera.stop();
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => VerificationResultScreen(
            store: widget.store,
            result: widget.store.previewVerification(code),
          ),
        ),
      );
    } finally {
      _opening = false;
      if (mounted && camera != null) unawaited(camera.start());
    }
  }

  void _onDetect(BarcodeCapture capture) {
    final value = capture.barcodes
        .map((barcode) => barcode.rawValue)
        .whereType<String>()
        .firstOrNull;
    if (value != null) unawaited(_preview(value));
  }

  /// Reads a QR code from a photo in the gallery.
  Future<void> _fromGallery() async {
    final camera = _camera;
    if (camera == null) {
      _samples();
      return;
    }
    try {
      final image = await ImagePicker().pickImage(source: ImageSource.gallery);
      if (image == null) return;
      final capture = await camera.analyzeImage(image.path);
      final value = capture?.barcodes
          .map((barcode) => barcode.rawValue)
          .whereType<String>()
          .firstOrNull;
      if (!mounted) return;
      if (value == null) {
        previewMessage(context, 'No QR code was found in that photo.');
      } else {
        await _preview(value);
      }
    } catch (_) {
      if (mounted) {
        previewMessage(context, 'That photo could not be read. Try another one.');
      }
    }
  }

  Future<void> _toggleTorch() async {
    final camera = _camera;
    if (camera == null) {
      previewMessage(context, 'The camera is off in this preview.');
      return;
    }
    try {
      await camera.toggleTorch();
      if (mounted) setState(() => _torch = !_torch);
    } catch (_) {
      if (mounted) previewMessage(context, 'This camera has no flash.');
    }
  }

  Widget _cameraError(MobileScannerException error) => Container(
    color: Colors.black,
    padding: const EdgeInsets.all(20),
    alignment: Alignment.center,
    child: Text(
      error.errorCode == MobileScannerErrorCode.permissionDenied
          ? 'Allow camera access in your phone settings, or enter the code below.'
          : 'The camera could not start. Enter the code below instead.',
      textAlign: TextAlign.center,
      style: const TextStyle(color: AndazColors.cream, fontSize: 12, height: 1.6),
    ),
  );
  Future<void> _enter() async {
    final code = TextEditingController();
    final form = GlobalKey<FormState>();
    final result = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (c) => Padding(
        padding: EdgeInsets.fromLTRB(
          24,
          24,
          24,
          MediaQuery.viewInsetsOf(c).bottom + 24,
        ),
        child: Form(
          key: form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const EditorialHeading('Enter verification code', size: 28),
              const SizedBox(height: 18),
              TextFormField(
                controller: code,
                autofocus: true,
                decoration: const InputDecoration(
                  labelText: 'Verification code',
                  hintText: 'ANDAZ-VERIFY:...',
                ),
                validator: (v) =>
                    v == null || v.trim().isEmpty ? 'Enter a code' : null,
              ),
              const SizedBox(height: 18),
              ElevatedButton(
                onPressed: () {
                  if (form.currentState!.validate()) {
                    Navigator.pop(c, code.text);
                  }
                },
                child: const Text('Review result'),
              ),
            ],
          ),
        ),
      ),
    );
    // The sheet's exit animation can still reference its controller.
    await Future<void>.delayed(const Duration(milliseconds: 300));
    code.dispose();
    if (result != null && mounted) _preview(result);
  }

  void _samples() => showModalBottomSheet<void>(
    context: context,
    builder: (c) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const EditorialHeading('Example codes', size: 28),
            const SizedBox(height: 12),
            const Text(
              'The camera is off in this preview. Choose an example code.',
              style: TextStyle(fontSize: 12, height: 1.7),
            ),
            ...[
              'ANDAZ-VERIFY-IVORY',
              'ANDAZ-VERIFY-REVOKED',
              'ANDAZ-VERIFY-UNAVAILABLE',
              'UNKNOWN',
            ].map(
              (s) => ListTile(
                title: Text(s, style: const TextStyle(fontSize: 12)),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  Navigator.pop(c);
                  _preview(s);
                },
              ),
            ),
          ],
        ),
      ),
    ),
  );
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AndazColors.ink,
    appBar: AppBar(
      backgroundColor: AndazColors.ink,
      foregroundColor: AndazColors.cream,
      leading: IconButton(
        tooltip: 'Close scanner',
        onPressed: () => Navigator.maybePop(context),
        icon: const Icon(Icons.close),
      ),
      title: const Text('Verify product', style: TextStyle(fontSize: 18)),
      actions: [
        IconButton(
          tooltip: _torch ? 'Turn flash off' : 'Turn flash on',
          onPressed: _toggleTorch,
          icon: Icon(_torch ? Icons.flash_on : Icons.flash_off),
        ),
      ],
    ),
    body: SafeArea(
      child: LayoutBuilder(
        builder: (context, c) => SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: c.maxHeight),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 28, 24, 10),
                  child: Column(
                    children: [
                      const Text(
                        'PRODUCT VERIFICATION',
                        style: TextStyle(
                          color: AndazColors.gold,
                          letterSpacing: 1.5,
                          fontSize: 10,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        _camera == null
                            ? 'Camera preview is off'
                            : 'Point your camera at the ANDAZ tag',
                        style: TextStyle(
                          color: AndazColors.cream,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 48),
                      Container(
                        width: 250,
                        height: 250,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(24),
                        ),
                        child: CustomPaint(
                          foregroundPainter: const _ScannerCorners(),
                          child: _camera != null
                              ? ClipRRect(
                                  borderRadius: BorderRadius.circular(24),
                                  child: MobileScanner(
                                    controller: _camera,
                                    onDetect: _onDetect,
                                    errorBuilder: (context, error) =>
                                        _cameraError(error),
                                  ),
                                )
                              : Stack(
                            alignment: Alignment.center,
                            children: [
                              Icon(
                                Icons.qr_code_2_rounded,
                                size: 140,
                                color: AndazColors.cream.withValues(alpha: .12),
                              ),
                              Container(
                                height: 2,
                                margin: const EdgeInsets.symmetric(
                                  horizontal: 18,
                                ),
                                color: AndazColors.gold,
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 30),
                      const Text(
                        'Position the QR code inside the frame',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AndazColors.cream,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'Every ANDAZ garment carries a QR tag linked to its catalog record.\nNo tag to scan? Enter the code printed under it.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AndazColors.gold,
                          fontSize: 11,
                          height: 1.8,
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AndazColors.cream,
                                side: const BorderSide(
                                  color: AndazColors.muted,
                                ),
                              ),
                              onPressed: _fromGallery,
                              icon: const Icon(
                                Icons.photo_library_outlined,
                                size: 19,
                              ),
                              label: const Text(
                                'From gallery',
                                style: TextStyle(fontSize: 12),
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AndazColors.cream,
                                foregroundColor: AndazColors.ink,
                              ),
                              onPressed: _enter,
                              icon: const Icon(
                                Icons.keyboard_outlined,
                                size: 19,
                              ),
                              label: const Text(
                                'Enter code',
                                style: TextStyle(fontSize: 12),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      TextButton(
                        onPressed: () =>
                            showVerificationHistory(context, widget.store),
                        child: const Text(
                          'Recent verifications',
                          style: TextStyle(
                            color: AndazColors.gold,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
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

class _ScannerCorners extends CustomPainter {
  const _ScannerCorners();
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AndazColors.gold
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    const length = 35.0;
    for (final corner in [
      const Offset(0, 0),
      Offset(size.width, 0),
      Offset(0, size.height),
      Offset(size.width, size.height),
    ]) {
      final dx = corner.dx == 0 ? 1 : -1;
      final dy = corner.dy == 0 ? 1 : -1;
      canvas.drawPath(
        Path()
          ..moveTo(corner.dx, corner.dy + dy * length)
          ..lineTo(corner.dx, corner.dy)
          ..lineTo(corner.dx + dx * length, corner.dy),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _ScannerCorners oldDelegate) => false;
}
