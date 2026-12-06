import 'package:flutter/widgets.dart';

/// Image provider for a stored photo: a web URL (uploaded) or a bundled asset.
ImageProvider photoProvider(String path) {
  if (path.startsWith('http')) return NetworkImage(path);
  return AssetImage(path);
}
