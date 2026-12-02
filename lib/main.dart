import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'app.dart';
import 'config/firebase_web.dart';
import 'l10n/locale_controller.dart';
import 'services/auth_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Android: android/app/google-services.json
  // iOS:     ios/Runner/GoogleService-Info.plist  (README-ді қараңыз)
  // Web:     lib/config/firebase_web.dart
  await Firebase.initializeApp(options: kIsWeb ? FirebaseWebConfig.options : null);
  await LocaleController.instance.load();
  unawaited(AuthService.instance.completeWebRedirect());

  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      statusBarBrightness: Brightness.dark,
    ),
  );

  runApp(const DoramaAlemApp());
}
