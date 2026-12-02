import 'package:flutter/widgets.dart';

/// Қосымшаның үш тілдегі мәтіндері: қазақ (kk), орыс (ru), ағылшын (en).
///
/// Қолдану: `S.of(context).home`
class S {
  S(this.lang);

  final String lang;

  static const supportedLanguages = ['kk', 'ru', 'en'];

  static const languageNames = {'kk': 'Қазақша', 'ru': 'Русский', 'en': 'English'};

  static S of(BuildContext context) {
    final code = Localizations.localeOf(context).languageCode;
    return S(supportedLanguages.contains(code) ? code : 'kk');
  }

  /// TMDB-ге жіберілетін тіл. TMDB-де қазақша аудармалар өте аз,
  /// сондықтан қазақ интерфейсінде дорама сипаттамалары орысша келеді.
  String get tmdbLanguage => lang == 'en' ? 'en-US' : 'ru-RU';

  /// Тест үшін: үш тілдің бірінде аудармасы жоқ кілттер.
  static List<String> missingTranslations() => [
    for (final e in _strings.entries)
      if (supportedLanguages.any((l) => (e.value[l] ?? '').isEmpty)) e.key,
  ];

  String _t(String key) => _strings[key]?[lang] ?? _strings[key]?['en'] ?? key;

  // ---------- Жалпы ----------
  String get appName => 'Dorama Alem';
  String get home => _t('home');
  String get search => _t('search');
  String get favorites => _t('favorites');
  String get profile => _t('profile');
  String get admin => _t('admin');
  String get retry => _t('retry');
  String get errorLoad => _t('errorLoad');
  String get save => _t('save');
  String get delete => _t('delete');
  String get edit => _t('edit');
  String get cancel => _t('cancel');
  String get yes => _t('yes');
  String get no => _t('no');
  String get seeAll => _t('seeAll');
  String get tmdbMissing => _t('tmdbMissing');

  // ---------- Кіру ----------
  String get login => _t('login');
  String get register => _t('register');
  String get email => _t('email');
  String get password => _t('password');
  String get confirmPassword => _t('confirmPassword');
  String get name => _t('name');
  String get forgotPassword => _t('forgotPassword');
  String get resetSent => _t('resetSent');
  String get noAccount => _t('noAccount');
  String get haveAccount => _t('haveAccount');
  String get logout => _t('logout');
  String get welcome => _t('welcome');
  String get errEmail => _t('errEmail');
  String get errPassword => _t('errPassword');
  String get errPasswordShort => _t('errPasswordShort');
  String get errPasswordMatch => _t('errPasswordMatch');
  String get errName => _t('errName');
  String get errGeneric => _t('errGeneric');
  String get errWrongCredentials => _t('errWrongCredentials');
  String get errEmailInUse => _t('errEmailInUse');
  String get errWeakPassword => _t('errWeakPassword');
  String get errNetwork => _t('errNetwork');
  String get aiBusy => _t('aiBusy');
  String get errTooMany => _t('errTooMany');
  String get continueWithGoogle => _t('continueWithGoogle');
  String get orWithEmail => _t('orWithEmail');
  String get welcomeBack => _t('welcomeBack');
  String get createAccount => _t('createAccount');
  String get authTagline => _t('authTagline');
  String get acceptTerms => _t('acceptTerms');
  String get errTerms => _t('errTerms');
  String get pwWeak => _t('pwWeak');
  String get pwMedium => _t('pwMedium');
  String get pwStrong => _t('pwStrong');
  String get errGoogle => _t('errGoogle');
  String get errAccountExists => _t('errAccountExists');
  String get registerSuccess => _t('registerSuccess');

  // ---------- Басты бет ----------
  String get trending => _t('trending');
  String get popular => _t('popular');
  String get topRated => _t('topRated');
  String get airingNow => _t('airingNow');
  String get korean => _t('korean');
  String get chinese => _t('chinese');
  String get japanese => _t('japanese');
  String get thai => _t('thai');
  String get taiwanese => _t('taiwanese');
  String get availableNow => _t('availableNow');
  String get continueWatching => _t('continueWatching');

  // ---------- Дорама беті ----------
  String get watch => _t('watch');
  String get trailer => _t('trailer');
  String get noTrailer => _t('noTrailer');
  String get myList => _t('myList');
  String get addedToFavorites => _t('addedToFavorites');
  String get removedFromFavorites => _t('removedFromFavorites');
  String get share => _t('share');
  String shareText(String title) => _t('shareText').replaceAll('{title}', title);
  String get seasons => _t('seasons');
  String season(int n) => _t('season').replaceAll('{n}', '$n');
  String get episodes => _t('episodes');
  String episode(int n) => _t('episode').replaceAll('{n}', '$n');
  String episodeShort(int s, int e) => 'S$s · E$e';
  String minutes(int n) => _t('minutes').replaceAll('{n}', '$n');
  String get cast => _t('cast');
  String get similar => _t('similar');
  String get overview => _t('overview');
  String get noOverview => _t('noOverview');
  String get comments => _t('comments');
  String get writeComment => _t('writeComment');
  String get send => _t('send');
  String get noComments => _t('noComments');
  String get yourRating => _t('yourRating');
  String get deleteCommentQ => _t('deleteCommentQ');
  String get noLink => _t('noLink');
  String get searchOnVk => _t('searchOnVk');
  String get linkSaved => _t('linkSaved');
  String get linkDeleted => _t('linkDeleted');
  String get vkLink => _t('vkLink');
  String get vkLinkHint => _t('vkLinkHint');
  String get errVkLink => _t('errVkLink');
  String get bulkLinks => _t('bulkLinks');
  String get bulkHint => _t('bulkHint');
  String bulkSaved(int n) => _t('bulkSaved').replaceAll('{n}', '$n');
  String episodesAvailable(int n) => _t('episodesAvailable').replaceAll('{n}', '$n');
  String get openInYoutube => _t('openInYoutube');
  String get playerError => _t('playerError');
  String get openInBrowser => _t('openInBrowser');
  String get status => _t('status');
  String get ended => _t('ended');
  String get ongoing => _t('ongoing');

  // ---------- Іздеу ----------
  String get searchHint => _t('searchHint');
  String get noResults => _t('noResults');
  String get allCountries => _t('allCountries');
  String get allGenres => _t('allGenres');
  String get sortPopular => _t('sortPopular');
  String get sortRating => _t('sortRating');
  String get sortNew => _t('sortNew');
  String countryName(String code) => _strings.containsKey('country_$code') ? _t('country_$code') : code;

  // ---------- Таңдаулы ----------
  String get emptyFavorites => _t('emptyFavorites');
  String get emptyFavoritesHint => _t('emptyFavoritesHint');

  // ---------- Актер ----------
  String get born => _t('born');
  String get biography => _t('biography');
  String get filmography => _t('filmography');

  // ---------- Профиль / админ ----------
  String get language => _t('language');
  String get role => _t('role');
  String roleName(String role) => _t('role_$role');
  String get users => _t('users');
  String get statistics => _t('statistics');
  String get showsWithLinks => _t('showsWithLinks');
  String get manageLinks => _t('manageLinks');
  String get manageLinksHint => _t('manageLinksHint');
  String get roleChanged => _t('roleChanged');
  String get about => _t('about');
  String get tmdbNotice => _t('tmdbNotice');
  String get editorTools => _t('editorTools');

  // ---------- AI ----------
  String get aiAssistant => _t('aiAssistant');
  String get aiWelcome => _t('aiWelcome');
  String get aiThinking => _t('aiThinking');
  String get aiHint => _t('aiHint');
  String get aiDisabled => _t('aiDisabled');
  String get aiImagePrompt => _t('aiImagePrompt');
  String get aiSystemLanguage => _t('aiSystemLanguage');
  String get clearChat => _t('clearChat');
  String get photoSent => _t('photoSent');
}

const Map<String, Map<String, String>> _strings = {
  'home': {'kk': 'Басты', 'ru': 'Главная', 'en': 'Home'},
  'search': {'kk': 'Іздеу', 'ru': 'Поиск', 'en': 'Search'},
  'favorites': {'kk': 'Таңдаулы', 'ru': 'Избранное', 'en': 'My list'},
  'profile': {'kk': 'Профиль', 'ru': 'Профиль', 'en': 'Profile'},
  'admin': {'kk': 'Басқару', 'ru': 'Управление', 'en': 'Admin'},
  'retry': {'kk': 'Қайталау', 'ru': 'Повторить', 'en': 'Retry'},
  'errorLoad': {
    'kk': 'Жүктеу мүмкін болмады. Интернетті тексеріңіз.',
    'ru': 'Не удалось загрузить. Проверьте интернет.',
    'en': 'Could not load. Check your connection.',
  },
  'save': {'kk': 'Сақтау', 'ru': 'Сохранить', 'en': 'Save'},
  'delete': {'kk': 'Жою', 'ru': 'Удалить', 'en': 'Delete'},
  'edit': {'kk': 'Өңдеу', 'ru': 'Изменить', 'en': 'Edit'},
  'cancel': {'kk': 'Болдырмау', 'ru': 'Отмена', 'en': 'Cancel'},
  'yes': {'kk': 'Иә', 'ru': 'Да', 'en': 'Yes'},
  'no': {'kk': 'Жоқ', 'ru': 'Нет', 'en': 'No'},
  'seeAll': {'kk': 'Барлығы', 'ru': 'Все', 'en': 'See all'},
  'tmdbMissing': {
    'kk': 'TMDB кілті орнатылмаған. lib/config/app_config.dart файлына кілтті қойыңыз.',
    'ru': 'Ключ TMDB не задан. Укажите его в lib/config/app_config.dart.',
    'en': 'TMDB key is missing. Set it in lib/config/app_config.dart.',
  },
  'login': {'kk': 'Кіру', 'ru': 'Войти', 'en': 'Sign in'},
  'register': {'kk': 'Тіркелу', 'ru': 'Регистрация', 'en': 'Sign up'},
  'email': {'kk': 'Email', 'ru': 'Email', 'en': 'Email'},
  'password': {'kk': 'Құпия сөз', 'ru': 'Пароль', 'en': 'Password'},
  'confirmPassword': {'kk': 'Құпия сөзді қайталаңыз', 'ru': 'Повторите пароль', 'en': 'Confirm password'},
  'name': {'kk': 'Аты-жөні', 'ru': 'Имя', 'en': 'Name'},
  'forgotPassword': {'kk': 'Құпия сөзді ұмыттыңыз ба?', 'ru': 'Забыли пароль?', 'en': 'Forgot password?'},
  'resetSent': {
    'kk': 'Құпия сөзді қалпына келтіру хаты жіберілді',
    'ru': 'Письмо для сброса пароля отправлено',
    'en': 'Password reset email sent',
  },
  'noAccount': {'kk': 'Аккаунтыңыз жоқ па?', 'ru': 'Нет аккаунта?', 'en': 'No account yet?'},
  'haveAccount': {'kk': 'Аккаунтыңыз бар ма?', 'ru': 'Уже есть аккаунт?', 'en': 'Already have an account?'},
  'logout': {'kk': 'Шығу', 'ru': 'Выйти', 'en': 'Sign out'},
  'welcome': {
    'kk': 'Дорама әлеміне қош келдіңіз',
    'ru': 'Добро пожаловать в мир дорам',
    'en': 'Welcome to the world of dramas',
  },
  'errEmail': {'kk': 'Дұрыс email енгізіңіз', 'ru': 'Введите корректный email', 'en': 'Enter a valid email'},
  'errPassword': {'kk': 'Құпия сөзді енгізіңіз', 'ru': 'Введите пароль', 'en': 'Enter your password'},
  'errPasswordShort': {'kk': 'Кемінде 6 таңба', 'ru': 'Минимум 6 символов', 'en': 'At least 6 characters'},
  'errPasswordMatch': {'kk': 'Құпия сөздер сәйкес емес', 'ru': 'Пароли не совпадают', 'en': 'Passwords do not match'},
  'errName': {'kk': 'Атыңызды енгізіңіз', 'ru': 'Введите имя', 'en': 'Enter your name'},
  'errGeneric': {
    'kk': 'Қате орын алды. Қайталап көріңіз.',
    'ru': 'Произошла ошибка. Попробуйте ещё раз.',
    'en': 'Something went wrong. Please try again.',
  },
  'errWrongCredentials': {
    'kk': 'Email немесе құпия сөз қате',
    'ru': 'Неверный email или пароль',
    'en': 'Wrong email or password',
  },
  'errEmailInUse': {
    'kk': 'Бұл email тіркелген',
    'ru': 'Этот email уже зарегистрирован',
    'en': 'This email is already registered',
  },
  'errWeakPassword': {'kk': 'Құпия сөз тым әлсіз', 'ru': 'Слишком простой пароль', 'en': 'Password is too weak'},
  'aiBusy': {
    'kk': 'DoramaAI қазір бос емес — сұраныс көп. Бір минуттан кейін қайта жазыңыз.',
    'ru': 'DoramaAI сейчас перегружен — слишком много запросов. Попробуйте через минуту.',
    'en': 'DoramaAI is busy right now — too many requests. Please try again in a minute.',
  },
  'errNetwork': {'kk': 'Интернет байланысы жоқ', 'ru': 'Нет подключения к интернету', 'en': 'No internet connection'},
  'errTooMany': {
    'kk': 'Тым көп әрекет. Кейінірек көріңіз.',
    'ru': 'Слишком много попыток. Попробуйте позже.',
    'en': 'Too many attempts. Try again later.',
  },
  'continueWithGoogle': {'kk': 'Google арқылы кіру', 'ru': 'Войти через Google', 'en': 'Continue with Google'},
  'orWithEmail': {'kk': 'немесе email арқылы', 'ru': 'или по email', 'en': 'or with email'},
  'welcomeBack': {'kk': 'Қайта қош келдіңіз!', 'ru': 'С возвращением!', 'en': 'Welcome back!'},
  'createAccount': {'kk': 'Аккаунт жасау', 'ru': 'Создать аккаунт', 'en': 'Create account'},
  'authTagline': {
    'kk': 'Мыңдаған корей, қытай, жапон дорамалары — бір жерде',
    'ru': 'Тысячи корейских, китайских и японских дорам — в одном месте',
    'en': 'Thousands of Korean, Chinese and Japanese dramas in one place',
  },
  'acceptTerms': {
    'kk': 'Қолдану ережелерімен келісемін',
    'ru': 'Я принимаю условия использования',
    'en': 'I accept the terms of use',
  },
  'errTerms': {'kk': 'Ережелермен келісу керек', 'ru': 'Нужно принять условия', 'en': 'Please accept the terms'},
  'pwWeak': {'kk': 'Әлсіз', 'ru': 'Слабый', 'en': 'Weak'},
  'pwMedium': {'kk': 'Орташа', 'ru': 'Средний', 'en': 'Medium'},
  'pwStrong': {'kk': 'Мықты', 'ru': 'Надёжный', 'en': 'Strong'},
  'errGoogle': {
    'kk': 'Google арқылы кіру сәтсіз аяқталды',
    'ru': 'Не удалось войти через Google',
    'en': 'Google sign-in failed',
  },
  'errAccountExists': {
    'kk': 'Бұл email басқа тәсілмен тіркелген. Сол тәсілмен кіріңіз.',
    'ru': 'Этот email уже зарегистрирован другим способом. Войдите им.',
    'en': 'This email is registered with another method. Sign in with it.',
  },
  'registerSuccess': {
    'kk': 'Тіркелу сәтті! Қош келдіңіз 🎉',
    'ru': 'Регистрация прошла успешно! Добро пожаловать 🎉',
    'en': 'You are in! Welcome 🎉',
  },
  'trending': {'kk': 'Апта трендтері', 'ru': 'В тренде', 'en': 'Trending this week'},
  'popular': {'kk': 'Танымал', 'ru': 'Популярное', 'en': 'Popular'},
  'topRated': {'kk': 'Ең жоғары рейтинг', 'ru': 'Лучшие по рейтингу', 'en': 'Top rated'},
  'airingNow': {'kk': 'Қазір эфирде', 'ru': 'Сейчас в эфире', 'en': 'Airing now'},
  'korean': {'kk': 'Корей дорамалары', 'ru': 'Корейские дорамы', 'en': 'Korean dramas'},
  'chinese': {'kk': 'Қытай дорамалары', 'ru': 'Китайские дорамы', 'en': 'Chinese dramas'},
  'japanese': {'kk': 'Жапон дорамалары', 'ru': 'Японские дорамы', 'en': 'Japanese dramas'},
  'thai': {'kk': 'Тай дорамалары', 'ru': 'Тайские дорамы', 'en': 'Thai dramas'},
  'taiwanese': {'kk': 'Тайвань дорамалары', 'ru': 'Тайваньские дорамы', 'en': 'Taiwanese dramas'},
  'availableNow': {'kk': 'Қосымшада қарауға болады', 'ru': 'Можно смотреть в приложении', 'en': 'Watch in the app'},
  'continueWatching': {'kk': 'Қарауды жалғастыру', 'ru': 'Продолжить просмотр', 'en': 'Continue watching'},
  'watch': {'kk': 'Қарау', 'ru': 'Смотреть', 'en': 'Watch'},
  'trailer': {'kk': 'Трейлер', 'ru': 'Трейлер', 'en': 'Trailer'},
  'noTrailer': {'kk': 'Трейлер табылмады', 'ru': 'Трейлер не найден', 'en': 'No trailer found'},
  'myList': {'kk': 'Таңдаулы', 'ru': 'В избранное', 'en': 'My list'},
  'addedToFavorites': {'kk': 'Таңдаулыға қосылды', 'ru': 'Добавлено в избранное', 'en': 'Added to My list'},
  'removedFromFavorites': {'kk': 'Таңдаулыдан алынды', 'ru': 'Удалено из избранного', 'en': 'Removed from My list'},
  'share': {'kk': 'Бөлісу', 'ru': 'Поделиться', 'en': 'Share'},
  'shareText': {
    'kk': '«{title}» дорамасын Dorama Alem қосымшасында қараңыз!',
    'ru': 'Смотри дораму «{title}» в приложении Dorama Alem!',
    'en': 'Watch “{title}” in the Dorama Alem app!',
  },
  'seasons': {'kk': 'Маусымдар', 'ru': 'Сезоны', 'en': 'Seasons'},
  'season': {'kk': '{n}-маусым', 'ru': 'Сезон {n}', 'en': 'Season {n}'},
  'episodes': {'kk': 'Сериялар', 'ru': 'Серии', 'en': 'Episodes'},
  'episode': {'kk': '{n}-серия', 'ru': 'Серия {n}', 'en': 'Episode {n}'},
  'minutes': {'kk': '{n} мин', 'ru': '{n} мин', 'en': '{n} min'},
  'cast': {'kk': 'Актерлер', 'ru': 'В ролях', 'en': 'Cast'},
  'similar': {'kk': 'Ұқсас дорамалар', 'ru': 'Похожие дорамы', 'en': 'More like this'},
  'overview': {'kk': 'Сипаттама', 'ru': 'Описание', 'en': 'Overview'},
  'noOverview': {'kk': 'Сипаттама әзірге жоқ', 'ru': 'Описания пока нет', 'en': 'No overview yet'},
  'comments': {'kk': 'Пікірлер', 'ru': 'Отзывы', 'en': 'Reviews'},
  'writeComment': {'kk': 'Пікіріңізді жазыңыз...', 'ru': 'Напишите отзыв...', 'en': 'Write a review...'},
  'send': {'kk': 'Жіберу', 'ru': 'Отправить', 'en': 'Send'},
  'noComments': {
    'kk': 'Әзірге пікір жоқ. Бірінші болыңыз!',
    'ru': 'Отзывов пока нет. Будьте первым!',
    'en': 'No reviews yet. Be the first!',
  },
  'yourRating': {'kk': 'Сіздің бағаңыз', 'ru': 'Ваша оценка', 'en': 'Your rating'},
  'deleteCommentQ': {'kk': 'Пікірді жою керек пе?', 'ru': 'Удалить отзыв?', 'en': 'Delete this review?'},
  'noLink': {
    'kk': 'Бұл серияға әзірге сілтеме қосылмаған',
    'ru': 'Для этой серии пока нет ссылки',
    'en': 'No link for this episode yet',
  },
  'searchOnVk': {'kk': 'VK Видеодан іздеу', 'ru': 'Найти на VK Видео', 'en': 'Search on VK Video'},
  'linkSaved': {'kk': 'Сілтеме сақталды', 'ru': 'Ссылка сохранена', 'en': 'Link saved'},
  'linkDeleted': {'kk': 'Сілтеме жойылды', 'ru': 'Ссылка удалена', 'en': 'Link deleted'},
  'vkLink': {'kk': 'VK сілтемесі', 'ru': 'Ссылка VK', 'en': 'VK link'},
  'vkLinkHint': {
    'kk': 'https://vkvideo.ru/video-123_456',
    'ru': 'https://vkvideo.ru/video-123_456',
    'en': 'https://vkvideo.ru/video-123_456',
  },
  'errVkLink': {
    'kk': 'VK видео сілтемесі емес (video-123_456 түрінде болуы керек)',
    'ru': 'Это не ссылка на видео VK (нужен вид video-123_456)',
    'en': 'Not a VK video link (expected video-123_456)',
  },
  'bulkLinks': {
    'kk': 'Барлық серияларды бірден қосу',
    'ru': 'Добавить все серии сразу',
    'en': 'Add all episodes at once',
  },
  'bulkHint': {
    'kk': 'Әр жолға бір сілтеме: 1-жол = 1-серия, 2-жол = 2-серия...',
    'ru': 'По одной ссылке на строку: 1-я строка = серия 1, 2-я = серия 2...',
    'en': 'One link per line: line 1 = episode 1, line 2 = episode 2...',
  },
  'bulkSaved': {'kk': '{n} сілтеме сақталды', 'ru': 'Сохранено ссылок: {n}', 'en': '{n} links saved'},
  'episodesAvailable': {'kk': '{n} серия қолжетімді', 'ru': 'Доступно серий: {n}', 'en': '{n} episodes available'},
  'openInYoutube': {'kk': 'YouTube-та ашу', 'ru': 'Открыть в YouTube', 'en': 'Open in YouTube'},
  'playerError': {'kk': 'Видео ашылмады', 'ru': 'Не удалось открыть видео', 'en': 'Could not open the video'},
  'openInBrowser': {'kk': 'Браузерде ашу', 'ru': 'Открыть в браузере', 'en': 'Open in browser'},
  'status': {'kk': 'Күйі', 'ru': 'Статус', 'en': 'Status'},
  'ended': {'kk': 'Аяқталған', 'ru': 'Завершён', 'en': 'Ended'},
  'ongoing': {'kk': 'Жалғасуда', 'ru': 'Выходит', 'en': 'Ongoing'},
  'searchHint': {'kk': 'Дорама атауы...', 'ru': 'Название дорамы...', 'en': 'Drama title...'},
  'noResults': {'kk': 'Ештеңе табылмады', 'ru': 'Ничего не найдено', 'en': 'Nothing found'},
  'allCountries': {'kk': 'Барлық елдер', 'ru': 'Все страны', 'en': 'All countries'},
  'allGenres': {'kk': 'Барлық жанрлар', 'ru': 'Все жанры', 'en': 'All genres'},
  'sortPopular': {'kk': 'Танымал', 'ru': 'Популярные', 'en': 'Popular'},
  'sortRating': {'kk': 'Рейтинг', 'ru': 'По рейтингу', 'en': 'Top rated'},
  'sortNew': {'kk': 'Жаңа', 'ru': 'Новые', 'en': 'Newest'},
  'country_KR': {'kk': 'Корея', 'ru': 'Корея', 'en': 'Korea'},
  'country_CN': {'kk': 'Қытай', 'ru': 'Китай', 'en': 'China'},
  'country_JP': {'kk': 'Жапония', 'ru': 'Япония', 'en': 'Japan'},
  'country_TH': {'kk': 'Тайланд', 'ru': 'Таиланд', 'en': 'Thailand'},
  'country_TW': {'kk': 'Тайвань', 'ru': 'Тайвань', 'en': 'Taiwan'},
  'emptyFavorites': {'kk': 'Таңдаулы тізім бос', 'ru': 'В избранном пусто', 'en': 'Your list is empty'},
  'emptyFavoritesHint': {
    'kk': 'Дорама бетіндегі ♥ белгісін басып қосыңыз',
    'ru': 'Нажмите ♥ на странице дорамы, чтобы добавить',
    'en': 'Tap ♥ on a drama page to add it here',
  },
  'born': {'kk': 'Туған күні', 'ru': 'Дата рождения', 'en': 'Born'},
  'biography': {'kk': 'Өмірбаяны', 'ru': 'Биография', 'en': 'Biography'},
  'filmography': {'kk': 'Дорамалары', 'ru': 'Дорамы', 'en': 'Dramas'},
  'language': {'kk': 'Тіл', 'ru': 'Язык', 'en': 'Language'},
  'role': {'kk': 'Рөлі', 'ru': 'Роль', 'en': 'Role'},
  'role_viewer': {'kk': 'Көрермен', 'ru': 'Зритель', 'en': 'Viewer'},
  'role_editor': {'kk': 'Редактор', 'ru': 'Редактор', 'en': 'Editor'},
  'role_admin': {'kk': 'Әкімші', 'ru': 'Администратор', 'en': 'Admin'},
  'users': {'kk': 'Пайдаланушылар', 'ru': 'Пользователи', 'en': 'Users'},
  'statistics': {'kk': 'Статистика', 'ru': 'Статистика', 'en': 'Statistics'},
  'showsWithLinks': {'kk': 'Сілтемесі бар дорамалар', 'ru': 'Дорамы со ссылками', 'en': 'Dramas with links'},
  'manageLinks': {'kk': 'VK сілтемелері', 'ru': 'Ссылки VK', 'en': 'VK links'},
  'manageLinksHint': {
    'kk': 'Дораманы тауып, оның бетінде сериялардың ✎ белгісін басыңыз',
    'ru': 'Найдите дораму и нажмите ✎ у серии на её странице',
    'en': 'Find a drama and tap ✎ next to an episode on its page',
  },
  'roleChanged': {'kk': 'Рөл өзгертілді', 'ru': 'Роль изменена', 'en': 'Role updated'},
  'about': {'kk': 'Қосымша туралы', 'ru': 'О приложении', 'en': 'About'},
  'tmdbNotice': {
    'kk': 'Дорамалар туралы деректер TMDB-ден алынады. Қосымшаны TMDB мақұлдамаған.',
    'ru': 'Данные о дорамах предоставлены TMDB. Приложение не одобрено TMDB.',
    'en': 'This product uses the TMDB API but is not endorsed or certified by TMDB.',
  },
  'editorTools': {'kk': 'Редактор құралдары', 'ru': 'Инструменты редактора', 'en': 'Editor tools'},
  'aiAssistant': {'kk': 'DoramaAI көмекші', 'ru': 'DoramaAI помощник', 'en': 'DoramaAI assistant'},
  'aiWelcome': {
    'kk':
        'Сәлем! 👋 Мен DoramaAI-мын.\n\n📺 Дорама ұсынамын\n🎭 Актерлер туралы айтамын\n📸 Суреттен актерді танимын\n\nҚандай дорама іздеп жүрсіз?',
    'ru':
        'Привет! 👋 Я DoramaAI.\n\n📺 Посоветую дораму\n🎭 Расскажу об актёрах\n📸 Узнаю актёра по фото\n\nКакую дораму ищете?',
    'en':
        'Hi! 👋 I am DoramaAI.\n\n📺 I recommend dramas\n🎭 I talk about actors\n📸 I recognise actors from photos\n\nWhat are you looking for?',
  },
  'aiThinking': {'kk': 'Ойланып жатыр...', 'ru': 'Думаю...', 'en': 'Thinking...'},
  'aiHint': {'kk': 'Хабар жазыңыз...', 'ru': 'Напишите сообщение...', 'en': 'Type a message...'},
  'aiDisabled': {
    'kk': 'AI кілті орнатылмаған (lib/config/app_config.dart → geminiKey).',
    'ru': 'Ключ AI не задан (lib/config/app_config.dart → geminiKey).',
    'en': 'AI key is not set (lib/config/app_config.dart → geminiKey).',
  },
  'aiImagePrompt': {
    'kk': 'Суреттегі адам кім? Егер белгілі актер болса, аты-жөнін және дорамаларын айт.',
    'ru': 'Кто на фото? Если это известный актёр, назови его и его дорамы.',
    'en': 'Who is in this photo? If it is a known actor, name them and their dramas.',
  },
  'aiSystemLanguage': {
    'kk': 'Тек қазақ тілінде жауап бер.',
    'ru': 'Отвечай только на русском языке.',
    'en': 'Answer only in English.',
  },
  'clearChat': {'kk': 'Чатты тазалау', 'ru': 'Очистить чат', 'en': 'Clear chat'},
  'photoSent': {'kk': '📸 Сурет', 'ru': '📸 Фото', 'en': '📸 Photo'},
};
