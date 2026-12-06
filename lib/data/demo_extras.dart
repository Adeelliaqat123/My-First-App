import 'demo_order.dart';

class SavedDemoAddress {
  const SavedDemoAddress({
    required this.id,
    required this.label,
    required this.delivery,
  });
  final String id, label;
  final DemoDeliveryAddress delivery;
}

enum DemoNoticeType { collection, order, account }

class DemoNotice {
  DemoNotice({
    required this.id,
    required this.title,
    required this.body,
    required this.type,
    this.entityId,
    this.isRead = false,
  }) : createdAt = DateTime.now();
  final String id, title, body;
  final DemoNoticeType type;
  final String? entityId;
  final DateTime createdAt;
  bool isRead;
}

enum DemoVerificationStatus {
  /// The tag matches an active product in the ANDAZ catalog (Firestore).
  verified,
  sampleMatch,
  invalid,
  revoked,
  unavailable,
}

class DemoVerification {
  DemoVerification({required this.code, required this.status, this.productId})
    : scannedAt = DateTime.now();
  final String code;
  final DemoVerificationStatus status;
  final String? productId;
  final DateTime scannedAt;
}

String verificationLabel(DemoVerificationStatus status) => switch (status) {
  DemoVerificationStatus.verified => 'Authentic ANDAZ product',
  DemoVerificationStatus.sampleMatch => 'Local record found',
  DemoVerificationStatus.invalid => 'No match found',
  DemoVerificationStatus.revoked => 'No longer listed',
  DemoVerificationStatus.unavailable => 'Verification unavailable',
};
