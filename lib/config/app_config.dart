/// Қосымшаның кілттері мен баптаулары.
///
/// Кілттер кодта сақталмайды (репозиторий ашық). Іске қосқанда беріледі:
///   flutter run --dart-define-from-file=secrets.json
/// secrets.json — secrets.example.json көшірмесі, ол .gitignore-да.
class AppConfig {
  AppConfig._();

  /// TMDB API кілті (v3 "API Key" немесе v4 "Read Access Token").
  /// Тегін: https://www.themoviedb.org/settings/api
  static const String tmdbKey = String.fromEnvironment('TMDB_KEY');

  /// Google AI Studio (Gemini) кілті — DoramaAI чаты үшін. Бос болса, чат өшірулі.
  /// Тегін: https://aistudio.google.com/apikey
  static const String geminiKey = String.fromEnvironment('GEMINI_KEY');

  /// Google арқылы кіру: Firebase жасаған OAuth клиенттері (google-services.json / GoogleService-Info.plist).
  /// Web client ID — Android-та idToken алу үшін міндетті.
  static const String googleWebClientId = '23839609656-e2av1s1sss7t5fv1tc0e1l5pifko2gbj.apps.googleusercontent.com';
  static const String googleIosClientId = '23839609656-e33hcrgks07bmmd6gjt8030dcdbn392l.apps.googleusercontent.com';

  /// Жаңа кілттерге қолжетімді модель (ескі gemini-2.5-flash жаңа пайдаланушыларға жабық).
  static const String geminiModel = 'gemini-3.8-flash';

  /// Дорамалар каталогына кіретін елдер (TMDB origin_country).
  static const List<String> dramaCountries = ['KR', 'CN', 'JP', 'TH', 'TW'];

  /// Дорама емес жанрлар: анимация, реалити, ток-шоу, жаңалықтар, балалар.
  static const String excludedGenres = '16|10764|10767|10763|10762';

  static bool get hasTmdbKey => tmdbKey.isNotEmpty;
  static bool get hasGeminiKey => geminiKey.isNotEmpty;
}
