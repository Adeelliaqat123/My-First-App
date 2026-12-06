import 'fake_auth_service.dart';
export 'fake_auth_service.dart';

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:andaz_store/widgets/brand_ui.dart';
import 'package:andaz_store/data/demo_store.dart';
import 'package:andaz_store/data/demo_order.dart';
export 'package:flutter/material.dart';
export 'package:flutter_test/flutter_test.dart';
export 'package:andaz_store/data/demo_store.dart';
export 'package:andaz_store/data/demo_order.dart';
export 'package:andaz_store/data/demo_extras.dart';

Future<void> loadTestFonts() async {
  await (FontLoader(
    'MaterialIcons',
  )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  await (FontLoader(
    'Manrope',
  )..addFont(rootBundle.load('assets/fonts/Manrope.ttf'))).load();
  await (FontLoader(
    'Cormorant',
  )..addFont(rootBundle.load('assets/fonts/CormorantGaramond.ttf'))).load();
}

const delivery = DemoDeliveryAddress(
  name: 'Sample Customer',
  email: 'sample@example.com',
  phone: '03001234567',
  line: '12 Sample Street',
  city: 'Lahore',
  province: 'Punjab',
  postalCode: '54000',
);
DemoOrder seedOrder(DemoStore store) {
  store.addToCart(store.products.first, 'M', 1);
  return store.createDemoOrder(delivery);
}

void viewport(WidgetTester tester, {double width = 390, double height = 844}) {
  tester.view.physicalSize = Size(width, height);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Widget testApp(Widget screen, {double scale = 1, AuthService? auth}) =>
    AuthScope(
      service: auth ?? FakeAuthService(),
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: andazTheme(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        home: screen,
      ),
    );
Future<void> tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> capture(WidgetTester tester, GlobalKey key, String name) async {
  if (!const bool.fromEnvironment('CAPTURE_UI')) return;
  await tester.runAsync(() async {
    final image =
        await (key.currentContext!.findRenderObject()! as RenderRepaintBoundary)
            .toImage(pixelRatio: 1);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    await Directory('build/reference-redesign/output').create(recursive: true);
    await File('build/reference-redesign/output/$name.png')
        .writeAsBytes(bytes!.buffer.asUint8List());
    image.dispose();
  });
}
