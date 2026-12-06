import 'dart:async';

import 'package:andaz_store/utils/app_features.dart';

/// Runs before every test file: no camera, web APIs or connectivity
/// listeners in automated tests.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  AppFeatures.liveServices = false;
  await testMain();
}
