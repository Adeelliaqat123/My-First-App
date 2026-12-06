import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';

import 'firebase_options.dart';
import 'services/supabase_service.dart';
import 'services/app_settings.dart';
import 'services/notification_service.dart';
import 'services/profile_repository.dart';

import 'screens/auth_gate.dart';
import 'widgets/brand_ui.dart';
import 'widgets/connection_banner.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await SupabaseService.initialize();
  await AppSettings.instance.load(PreferencesSettings());
  await NotificationService.instance.initialize();
  runApp(const AndazApp());
}

class AndazApp extends StatelessWidget {
  const AndazApp({super.key});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: AppSettings.instance,
    builder: (context, _) => MaterialApp(
      title: 'ANDAZ Clothing Store',
      debugShowCheckedModeBanner: false,
      theme: andazTheme(),
      darkTheme: andazDarkTheme(),
      themeMode: AppSettings.instance.themeMode,
      builder: (context, child) => AppSettings.instance.applyTextSize(
        context,
        ConnectionBanner(child: child ?? const SizedBox.shrink()),
      ),
      home: const SplashScreen(),
    ),
  );
}

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          padding: EdgeInsets.symmetric(
            horizontal: constraints.maxWidth < 360 ? 24 : 32,
            vertical: 24,
          ),
          child: SizedBox(
            width: double.infinity,
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: 440,
                  minHeight: (constraints.maxHeight - 48).clamp(
                    0,
                    double.infinity,
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 24),
                      child: Column(
                        children: [
                          Semantics(
                            label: 'Andaz Store logo',
                            image: true,
                            child: Container(
                              width: 94,
                              height: 94,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(27),
                                border: Border.all(
                                  color: AndazColors.gold,
                                  width: 1.5,
                                ),
                              ),
                              child: const Icon(
                                Icons.verified_user_outlined,
                                size: 48,
                                color: AndazColors.bronze,
                              ),
                            ),
                          ),
                          const SizedBox(height: 24),
                          const Text(
                            'ANDAZ',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: 'Cormorant',
                              fontSize: 54,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 8,
                            ),
                          ),
                          const Text(
                            'STORE',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 10,
                              color: AndazColors.bronze,
                              letterSpacing: 5,
                            ),
                          ),
                          const SizedBox(height: 18),
                          const Text(
                            'Authentic fashion, verified.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 13,
                              color: AndazColors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          ElevatedButton(
                            onPressed: () => Navigator.push(
                              context,
                              MaterialPageRoute<void>(
                                settings: const RouteSettings(name: '/home'),
                                builder: (_) => const AuthGate(),
                              ),
                            ),
                            child: const Text('Get Started'),
                          ),
                          const SizedBox(height: 24),
                          const Center(
                            child: FractionallySizedBox(
                              widthFactor: .35,
                              child: LinearProgressIndicator(
                                value: 1,
                                minHeight: 3,
                                color: AndazColors.gold,
                                backgroundColor: AndazColors.line,
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            'Version 1.0',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 10,
                              color: AndazColors.muted,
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
      ),
    ),
  );
}
