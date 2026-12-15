import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'firebase_options.dart';
import 'screens/forgot_password_screen.dart';
import 'screens/splash_screen.dart';
import 'services/notification_service.dart';

// ============================================================
// NAVIGATOR KEY
// ============================================================

final GlobalKey<NavigatorState> navigatorKey =
GlobalKey<NavigatorState>();

// ============================================================
// MAIN
// ============================================================

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // ============================================================
  // FIREBASE
  // ============================================================

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // ============================================================
  // SUPABASE
  // ============================================================

  await Supabase.initialize(
    url: 'https://wcklsnmamcviatgyhvod.supabase.co',
    publishableKey:
    'sb_publishable_WmmMkJX4QonoAxKcJ-WAqQ_fMHn3ojx',
  );

  // ============================================================
  // NOTIFICATIONS
  // ============================================================

  await NotificationService.instance.initialize();

  // ============================================================
  // START APP
  // ============================================================

  runApp(
    const AIStudyAssistantApp(),
  );
}

// ============================================================
// MAIN APP
// ============================================================

class AIStudyAssistantApp extends StatefulWidget {
  const AIStudyAssistantApp({
    super.key,
  });

  @override
  State<AIStudyAssistantApp> createState() =>
      _AIStudyAssistantAppState();
}

class _AIStudyAssistantAppState
    extends State<AIStudyAssistantApp> {

  // ============================================================
  // AUTH LISTENER
  // ============================================================

  @override
  void initState() {
    super.initState();

    final supabase = Supabase.instance.client;

    supabase.auth.onAuthStateChange.listen(
          (data) {
        final event = data.event;

        // ========================================================
        // PASSWORD RECOVERY
        // ========================================================

        if (event == AuthChangeEvent.passwordRecovery) {
          final context = navigatorKey.currentContext;

          if (context == null) {
            return;
          }

          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (context) =>
              const ForgotPasswordScreen(),
            ),
          );
        }
      },
      onError: (error, stackTrace) {
        debugPrint(
          'Supabase Auth error: $error',
        );
      },
    );
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: navigatorKey,

      debugShowCheckedModeBanner: false,

      title: 'AI Study Assistant',

      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.blue,
        ),
        useMaterial3: true,
      ),

      // ========================================================
      // SPLASH SCREEN FIRST
      // ========================================================

      home: const SplashScreen(),
    );
  }
}