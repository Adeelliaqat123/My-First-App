/// Content of the QR tag printed for every ANDAZ product.
const productQrPrefix = 'ANDAZ-VERIFY:';

String productQrPayload(String productId) => '$productQrPrefix$productId';

/// The product ID inside a scanned or typed code, or null if it is not an
/// ANDAZ product tag. The prefix is case-insensitive; IDs are not.
String? productIdFromQr(String code) {
  final text = code.trim();
  if (text.length <= productQrPrefix.length ||
      text.substring(0, productQrPrefix.length).toUpperCase() !=
          productQrPrefix) {
    return null;
  }
  final id = text.substring(productQrPrefix.length).trim();
  return RegExp(r'^[A-Za-z0-9_-]{1,128}$').hasMatch(id) ? id : null;
}
