import 'test_support.dart';

import 'package:andaz_store/splash_screen.dart';
import 'package:andaz_store/screens/login_screen.dart';
import 'package:andaz_store/screens/sign_up_screen.dart';
import 'package:andaz_store/screens/home_screen.dart';
import 'package:andaz_store/screens/forgot_password_screen.dart';
import 'package:andaz_store/screens/profile_screen.dart';
import 'package:andaz_store/screens/edit_profile_screen.dart';

void main() {
  setUpAll(loadTestFonts);
  testWidgets('Splash enters login and empty credentials are rejected', (
    tester,
  ) async {
    viewport(tester);
    await tester.pumpWidget(
      AuthScope(service: FakeAuthService(), child: const AndazApp()),
    );
    await tester.pumpAndSettle();
    await tap(tester, find.text('Get Started'));
    expect(find.byType(LoginScreen), findsOneWidget);
    await tap(tester, find.text('Login'));
    expect(find.text('Please enter a valid email'), findsOneWidget);
    expect(find.text('Please enter your password'), findsOneWidget);
    await tester.enterText(
      find.byType(TextFormField).first,
      'sample@example.com',
    );
    await tester.enterText(find.byType(TextFormField).last, 'sample-only');
    await tap(tester, find.text('Login'));
    expect(find.byType(HomeScreen), findsOneWidget);
  });
  testWidgets(
    'Signup validates password confirmation and agreement before navigation',
    (tester) async {
      viewport(tester);
      await tester.pumpWidget(testApp(const SignUpScreen()));
      await tester.pumpAndSettle();
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'Sample Student');
      await tester.enterText(fields.at(1), 'sample@example.com');
      await tester.enterText(fields.at(2), 'sample-only');
      await tester.enterText(fields.at(3), 'mismatch');
      await tap(tester, find.text('Create account').last);
      expect(find.text('Passwords do not match'), findsOneWidget);
      await tester.enterText(fields.at(3), 'sample-only');
      await tap(tester, find.text('Create account').last);
      expect(find.byType(HomeScreen), findsNothing);
      await tap(tester, find.byType(Checkbox));
      await tap(tester, find.text('Create account').last);
      expect(find.byType(HomeScreen), findsOneWidget);
    },
  );
  testWidgets(
    'Password reset displays a local view and never claims email was sent',
    (tester) async {
      viewport(tester);
      await tester.pumpWidget(testApp(const ForgotPasswordScreen()));
      await tester.pumpAndSettle();
      await tap(tester, find.text('Send reset link'));
      expect(find.text('Please enter a valid email'), findsOneWidget);
      await tester.enterText(find.byType(TextFormField), 'sample@example.com');
      await tap(tester, find.text('Send reset link'));
      expect(find.textContaining('If an account exists'), findsOneWidget);
    },
  );
  testWidgets(
    'Profile editing updates the shared session and returns to profile',
    (tester) async {
      viewport(tester);
      final s = DemoStore(includeFixtures: true);
      addTearDown(s.dispose);
      await tester.pumpWidget(testApp(ProfileScreen(store: s)));
      await tester.pumpAndSettle();
      await tap(tester, find.byTooltip('Edit profile'));
      expect(find.byType(EditProfileScreen), findsOneWidget);
      await tester.enterText(
        find.byType(TextFormField).first,
        'New Sample Name',
      );
      await tap(tester, find.text('Save changes'));
      expect(s.displayName, 'New Sample Name');
      expect(find.text('New Sample Name'), findsOneWidget);
    },
  );
}
