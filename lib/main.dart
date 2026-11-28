import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'auth/screens/splash_screen.dart';
import 'core/app_theme.dart';
import 'core/theme_controller.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    }
  } on FirebaseException catch (e) {
    if (e.code != 'duplicate-app') rethrow;
  }

  runApp(const MiniTubeApp()); 
}

class MiniTubeApp extends StatelessWidget {
  const MiniTubeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: ThemeController.instance,
      builder: (_, __) => MaterialApp(
        title: 'MiniTube',
        debugShowCheckedModeBanner: false,
        themeMode: ThemeController.instance.mode,
        theme: AppTheme.light, 
        darkTheme: AppTheme.dark,
        home: const SplashScreen(), 
      ),
    );
  }
}