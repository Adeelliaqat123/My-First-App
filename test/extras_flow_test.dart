import 'test_support.dart';

import 'package:andaz_store/screens/qr_scanner_screen.dart';
import 'package:andaz_store/screens/verification_result_screen.dart';
import 'package:andaz_store/screens/notifications_screen.dart';
import 'package:andaz_store/screens/settings_screen.dart';
import 'package:andaz_store/screens/offline_sync_screen.dart';

void main() {
  setUpAll(loadTestFonts);
  test('QR recognizes only known fixtures and bounds local history', () {
    final s = DemoStore(includeFixtures: true);
    addTearDown(s.dispose);
    expect(
      s.previewVerification('andaz-verify-ivory').status,
      DemoVerificationStatus.sampleMatch,
    );
    expect(
      s.previewVerification('ANDAZ-VERIFY-REVOKED').status,
      DemoVerificationStatus.revoked,
    );
    expect(
      s.previewVerification('ANDAZ-VERIFY-UNAVAILABLE').status,
      DemoVerificationStatus.unavailable,
    );
    expect(
      s.previewVerification('{"authentic":true}').status,
      DemoVerificationStatus.invalid,
    );
    for (var i = 0; i < 30; i++) {
      s.previewVerification('unknown$i');
    }
    expect(s.verificationHistory.length, 20);
  });
  test(
    'Saved addresses maintain default and historical delivery snapshots',
    () {
      final s = DemoStore(includeFixtures: true);
      addTearDown(s.dispose);
      s.saveAddress(delivery, label: 'Home', makeDefault: true);
      final id = s.savedAddresses.single.id;
      final o = seedOrder(s);
      s.deleteAddress(id);
      expect(s.defaultDelivery, isNull);
      expect(o.delivery.city, 'Lahore');
    },
  );
  testWidgets('Scanner manual entry opens truthful local result', (
    tester,
  ) async {
    viewport(tester);
    final s = DemoStore(includeFixtures: true);
    addTearDown(s.dispose);
    await tester.pumpWidget(testApp(QrScannerScreen(store: s)));
    await tester.pumpAndSettle();
    await tap(tester, find.text('Enter code'));
    await tester.enterText(find.byType(TextFormField), 'ANDAZ-VERIFY-IVORY');
    await tap(tester, find.text('Review result'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(find.byType(VerificationResultScreen), findsOneWidget);
    expect(find.text('Local record found'), findsNWidgets(2));
    expect(s.verificationHistory.length, 1);
    expect(tester.takeException(), isNull);
  });
  testWidgets('Inbox reads and routes account notification to settings', (
    tester,
  ) async {
    viewport(tester);
    final s = DemoStore(includeFixtures: true);
    addTearDown(s.dispose);
    await tester.pumpWidget(testApp(NotificationsScreen(store: s)));
    await tester.pumpAndSettle();
    await tap(tester, find.text('Welcome to your ANDAZ'));
    expect(find.byType(SettingsScreen), findsOneWidget);
    expect(s.unreadNotices, 1);
  });
  testWidgets('Offline local view never creates or replays orders', (
    tester,
  ) async {
    viewport(tester);
    final s = DemoStore(includeFixtures: true);
    addTearDown(s.dispose);
    await tester.pumpWidget(testApp(OfflineSyncScreen(store: s)));
    await tester.pumpAndSettle();
    await tap(tester, find.text('Simulate offline'));
    await tap(tester, find.text('Queue change'));
    expect(s.pendingPreviewChanges, 1);
    await tap(tester, find.text('Retry sync'));
    expect(s.pendingPreviewChanges, 1);
    expect(s.orders, isEmpty);
    await tap(tester, find.text('Simulate offline'));
    await tap(tester, find.text('Retry sync'));
    expect(s.pendingPreviewChanges, 0);
    expect(s.orders, isEmpty);
  });
}
