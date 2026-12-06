/// Switches for features that need real devices or the network.
///
/// The widget tests turn these off (see test/test_support.dart) so they never
/// open the camera, call web APIs or listen to connectivity.
abstract final class AppFeatures {
  static bool liveServices = true;
}
