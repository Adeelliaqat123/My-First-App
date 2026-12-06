import 'package:firebase_auth/firebase_auth.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Supabase stores product images; Firebase remains the identity provider.
/// Publishable keys are client configuration, never server/admin credentials.
abstract final class SupabaseService {
  static const projectUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://rzbjepevmutsrslgpxye.supabase.co',
  );
  static const publishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
    defaultValue: 'sb_publishable_1mr086XpKP8OhvQT4EXoMQ_K61UnVv2',
  );

  static Future<void> initialize() async {
    await Supabase.initialize(
      url: projectUrl,
      publishableKey: publishableKey,
      debug: false,
      // Obtain a current Firebase token per request; do not copy or store it.
      // Supabase must trust andaz-development before protected requests work.
      accessToken: () =>
          FirebaseAuth.instance.currentUser?.getIdToken() ??
          Future<String?>.value(null),
    );
  }

  static SupabaseClient get client => Supabase.instance.client;
}
