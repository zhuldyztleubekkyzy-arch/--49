import 'package:firebase_core/firebase_core.dart';

/// Firebase баптаулары — тек веб-нұсқа (PWA) үшін.
/// Android/iOS өз файлдарын қолданады (google-services.json / GoogleService-Info.plist).
///
/// Мәндер: Firebase Console → Project settings → Your apps → Web app → SDK setup → Config.
class FirebaseWebConfig {
  FirebaseWebConfig._();

  static const String apiKey = 'AIzaSyBpTS1dNL859mGmPFWQbIp6_oHF4souEgw';
  static const String appId = '1:23839609656:web:29ef48fcfebb40fcfd67cd';

  static const FirebaseOptions options = FirebaseOptions(
    apiKey: apiKey,
    appId: appId,
    messagingSenderId: '23839609656',
    projectId: 'dorama-alem',
    // Сайт Firebase Hosting-те (dorama-alem.web.app) тұрады, сондықтан кіру сол доменде өтеді:
    // iPhone-дағы «Үй экранына» қосылған қосымшада кіру осылай сенімді жұмыс істейді.
    authDomain: 'dorama-alem.web.app',
    storageBucket: 'dorama-alem.firebasestorage.app',
  );
}
