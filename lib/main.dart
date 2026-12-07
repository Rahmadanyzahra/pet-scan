import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
// Optional generated firebase_options.dart (if you ran `flutterfire configure`)
// If not present, Firebase.initializeApp() will try to use platform defaults.
// To generate firebase_options.dart use the flutterfire CLI.
// import 'firebase_options.dart';
import 'screens/start_screen.dart';
import 'screens/login_screen.dart';
import 'screens/register_screen.dart';
import 'screens/login_user_screen.dart';
import 'screens/camera_rules_screen.dart';
import 'screens/camera_capture_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    // Prefer explicit options if available
    // await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
    await Firebase.initializeApp();
  } catch (_) {
    // If Firebase isn't configured, app will still work locally for non-Firebase features
    // but Firestore/Storage calls will fail until configured.
  }

  runApp(const PetScanApp());
}

class PetScanApp extends StatelessWidget {
  const PetScanApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Pet Scan',
      debugShowCheckedModeBanner: false,
  // Kunci skala teks di semua perangkat (tidak ada penskalaan otomatis pada layar besar)
      builder: (context, child) {
        final mq = MediaQuery.of(context);
        return MediaQuery(
          data: mq.copyWith(textScaler: const TextScaler.linear(1.0)),
          // Jaga overlay (SnackBar, dialog) tetap berfungsi; halaman akan menggunakan AppLayout secara individual.
          child: child ?? const SizedBox.shrink(),
        );
      },
      initialRoute: '/start',
      routes: {
        '/start': (context) => const StartScreen(),
        '/login': (context) => const LoginScreen(),
        '/register': (context) => const RegisterScreen(),
        '/login_user': (context) => const LoginUserScreen(),
      },
      onGenerateRoute: (settings) {
        if (settings.name == '/camera_rules') {
          final args = settings.arguments as Map<String, dynamic>;
          return MaterialPageRoute(
            builder: (context) => CameraRulesScreen(
                userImageUrl: args['userImageUrl'], userId: args['userId']),
          );
        }
        if (settings.name == '/camera_capture') {
          final args = settings.arguments as Map<String, dynamic>;
          return MaterialPageRoute(
            builder: (context) => CameraCaptureScreen(userImageUrl: args['userImageUrl'], userId: args['userId']),
          );
        }
        return null; // fallback untuk rute yang tidak dikenal
      },
    );
  }
}