import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';

import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/providers/settings_provider.dart';

// a provider used by the rest of the app to know whether Firebase was
// successfully initialized.  this defaults to true but will be overridden
// in main() when initialization fails.
final firebaseInitializedProvider = Provider<bool>((ref) => true);

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  var initialized = false;

  try {
    final options = DefaultFirebaseOptions.currentPlatform;
    if (options == null) {
      throw Exception(
        'FirebaseOptions.currentPlatform is null. Did you generate firebase_options.dart using `flutterfire configure`?',
      );
    }

    await Firebase.initializeApp(options: options);
    initialized = true;
  } catch (e, stack) {
    // print full details so the real error isn’t hidden by bad interpolation
    debugPrint('Firebase initialization failed: $e');
    debugPrint(stack.toString());
  }
  
  

  runApp(
    ProviderScope(
      overrides: [firebaseInitializedProvider.overrideWithValue(initialized)],

      
      
      
      
      child: const MyApp(),
    ),
  );
}

class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    ThemeMode mode;
    switch (settings.theme) {
      case ThemeOption.dark:
        mode = ThemeMode.dark;
        break;
      case ThemeOption.light:
        mode = ThemeMode.light;
        break;
      case ThemeOption.system:
        mode = ThemeMode.system;
        break;
    }

    return MaterialApp.router(
      title: 'જલ્સો',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: mode,
      routerConfig: appRouter,
    );
  }
}
