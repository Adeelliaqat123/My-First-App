import 'package:andaz_store/screens/auth_gate.dart';
import 'package:andaz_store/screens/admin_dashboard_screen.dart';

import 'test_support.dart';

import 'package:andaz_store/screens/login_screen.dart';
import 'package:andaz_store/screens/sign_up_screen.dart';
import 'package:andaz_store/screens/home_screen.dart';
import 'package:andaz_store/screens/forgot_password_screen.dart';
import 'package:andaz_store/screens/profile_screen.dart';

void main() {
  setUpAll(loadTestFonts);
  testWidgets('Authorized admin opens dashboard instead of customer home', (
    tester,
  ) async {
    viewport(tester);
    final auth = FakeAuthService()..isAdmin = true;
    auth.setUser(
      const AuthIdentity(uid: 'admin-uid', email: 'admin@example.com'),
    );
    await tester.pumpWidget(testApp(const AuthGate(), auth: auth));
    await tester.pumpAndSettle();
    expect(find.byType(AdminDashboardScreen), findsOneWidget);
    expect(find.byType(HomeScreen), findsNothing);
  });
  testWidgets('Missing admin permission opens customer home', (tester) async {
    viewport(tester);
    final auth = FakeAuthService();
    auth.setUser(
      const AuthIdentity(uid: 'customer-uid', email: 'customer@example.com'),
    );
    await tester.pumpWidget(testApp(const AuthGate(), auth: auth));
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.byType(AdminDashboardScreen), findsNothing);
  });
  testWidgets('Admin lookup failure blocks dashboard and offers retry', (
    tester,
  ) async {
    viewport(tester);
    final auth = FakeAuthService()..adminLookupFails = true;
    auth.setUser(
      const AuthIdentity(uid: 'admin-uid', email: 'admin@example.com'),
    );
    await tester.pumpWidget(testApp(const AuthGate(), auth: auth));
    await tester.pumpAndSettle();
    expect(find.text('Unable to check account access.'), findsOneWidget);
    expect(find.byType(AdminDashboardScreen), findsNothing);
    auth
      ..adminLookupFails = false
      ..isAdmin = true;
    await tap(tester, find.text('Retry'));
    expect(find.byType(AdminDashboardScreen), findsOneWidget);
  });

  testWidgets('Successful authentication opens catalog through the gate', (
    tester,
  ) async {
    viewport(tester);
    final auth = FakeAuthService();
    await tester.pumpWidget(testApp(const LoginScreen(), auth: auth));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextFormField).first,
      'customer@example.com',
    );
    await tester.enterText(find.byType(TextFormField).last, 'private-password');
    await tap(tester, find.byType(Checkbox));
    await tap(tester, find.text('Login'));
    expect(auth.signInCalls, 1);
    expect(auth.remembered, isFalse);
    expect(find.byType(HomeScreen), findsOneWidget);
  });
  testWidgets('Rejected credentials show an error and never open Home', (
    tester,
  ) async {
    viewport(tester);
    final auth = FakeAuthService()
      ..failNext = const AuthFailure('Email or password is incorrect.');
    await tester.pumpWidget(testApp(const LoginScreen(), auth: auth));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextFormField).first,
      'customer@example.com',
    );
    await tester.enterText(find.byType(TextFormField).last, 'wrong-password');
    await tap(tester, find.text('Login'));
    expect(find.byType(HomeScreen), findsNothing);
    expect(find.text('Email or password is incorrect.'), findsOneWidget);
    expect(auth.currentUser, isNull);
  });
  testWidgets('Reset success follows a successful service request', (
    tester,
  ) async {
    viewport(tester);
    final auth = FakeAuthService();
    await tester.pumpWidget(
      testApp(
        const ForgotPasswordScreen(initialEmail: 'customer@example.com'),
        auth: auth,
      ),
    );
    await tester.pumpAndSettle();
    await tap(tester, find.text('Send reset link'));
    expect(auth.resetCalls, 1);
    expect(find.text('Check your inbox'), findsOneWidget);
  });
  testWidgets('Reset failures do not show success', (tester) async {
    viewport(tester);
    final auth = FakeAuthService()
      ..failNext = const AuthFailure(
        'Check your internet connection and try again.',
      );
    await tester.pumpWidget(
      testApp(
        const ForgotPasswordScreen(initialEmail: 'customer@example.com'),
        auth: auth,
      ),
    );
    await tester.pumpAndSettle();
    await tap(tester, find.text('Send reset link'));
    expect(find.text('Check your inbox'), findsNothing);
    expect(
      find.text('Check your internet connection and try again.'),
      findsOneWidget,
    );
  });
  testWidgets('Gate restores user identity and logout clears the session', (
    tester,
  ) async {
    viewport(tester);
    final auth = FakeAuthService()
      ..setUser(
        const AuthIdentity(
          uid: 'existing-user',
          email: 'existing@example.com',
          name: 'Existing Customer',
        ),
      );
    await tester.pumpWidget(testApp(const AuthGate(), auth: auth));
    await tester.pumpAndSettle();
    final home = tester.widget<HomeScreen>(find.byType(HomeScreen));
    expect(home.email, 'existing@example.com');
    expect(home.displayName, 'Existing Customer');
    await tap(tester, find.text('Profile'));
    expect(find.byType(ProfileScreen), findsOneWidget);
    await tap(tester, find.text('Log out'));
    expect(auth.signOutCalls, 1);
    expect(auth.currentUser, isNull);
    expect(find.byType(HomeScreen), findsNothing);
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('Signed-out gate never exposes Home', (tester) async {
    viewport(tester);
    await tester.pumpWidget(testApp(const AuthGate()));
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.byType(HomeScreen), findsNothing);
  });
  testWidgets('Signup errors keep the form and do not enter Home', (
    tester,
  ) async {
    viewport(tester);
    final auth = FakeAuthService()
      ..failNext = const AuthFailure(
        'An account already exists with this email.',
      );
    await tester.pumpWidget(testApp(const SignUpScreen(), auth: auth));
    await tester.pumpAndSettle();
    final fields = find.byType(TextFormField);
    for (final entry in [
      'Test Customer',
      'test@example.com',
      'private-password',
      'private-password',
    ].asMap().entries) {
      await tester.enterText(fields.at(entry.key), entry.value);
    }
    await tap(tester, find.byType(Checkbox));
    await tap(tester, find.text('Create account').last);
    expect(auth.signupCalls, 1);
    expect(find.byType(HomeScreen), findsNothing);
    expect(
      find.text('An account already exists with this email.'),
      findsOneWidget,
    );
  });
  test('Authentication errors use safe readable messages', () {
    expect(
      authErrorMessage('invalid-credential'),
      'Email or password is incorrect.',
    );
    expect(
      authErrorMessage('user-not-found'),
      authErrorMessage('wrong-password'),
    );
    expect(
      authErrorMessage('email-already-in-use'),
      contains('already exists'),
    );
    expect(authErrorMessage('network-request-failed'), contains('internet'));
    expect(authErrorMessage('unknown'), isNot(contains('Exception')));
  });
}
