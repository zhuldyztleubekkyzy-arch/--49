<div align="center">

<img src="assets/icon/app_icon.png" width="120" alt="Dorama Alem">

# Dorama Alem 2.0

**Мир дорам в одном приложении** — Корея, Китай, Япония, Таиланд, Тайвань.
Android · iPhone · веб (PWA) · қазақша / русский / English

[Қазақша нұсқасы](README.kk.md)

[![Build](https://github.com/zhuldyztleubekkyzy-arch/--49/actions/workflows/build.yml/badge.svg)](https://github.com/zhuldyztleubekkyzy-arch/--49/actions/workflows/build.yml)
![Flutter](https://img.shields.io/badge/Flutter-3.50-02569B?logo=flutter)
![Firebase](https://img.shields.io/badge/Firebase-Spark-FFCA28?logo=firebase&logoColor=black)
![Platforms](https://img.shields.io/badge/platforms-Android%20%7C%20iOS%20%7C%20Web-informational)

### [▶ Открыть онлайн: dorama-alem.web.app](https://dorama-alem.web.app) &nbsp;·&nbsp; [⬇ Скачать APK](https://github.com/zhuldyztleubekkyzy-arch/--49/releases/latest)

</div>

---

## Содержание

1. [Как запустить](#-как-запустить)
2. [О проекте](#-о-проекте)
3. [Возможности](#-возможности)
4. [Архитектура и технологии](#-архитектура-и-технологии)
5. [База данных и безопасность](#-база-данных-и-безопасность)
6. [Роли и админ-панель](#-роли-и-админ-панель)
7. [Тестирование и качество](#-тестирование-и-качество)
8. [Структура проекта](#-структура-проекта)
9. [Что изменилось в версии 2.0](#-что-изменилось-в-версии-20)
10. [Ограничения и планы](#-ограничения-и-планы)

---

## 🚀 Как запустить

### Вариант 1. Без установки — в браузере

Откройте **https://dorama-alem.web.app**. На iPhone: Safari → «Поделиться» → **«На экран Домой»** — приложение появится иконкой и будет открываться на весь экран.

### Вариант 2. Готовый APK на Android

Откройте [Releases](https://github.com/zhuldyztleubekkyzy-arch/--49/releases/latest), скачайте `dorama-alem.apk` и установите (разрешите установку из неизвестных источников). Свежая сборка с каждого коммита лежит во вкладке **Actions → Build → Artifacts**.

### Вариант 3. Из исходников

**Нужно:** [Flutter 3.50+](https://docs.flutter.dev/get-started/install) (Dart 3.8+), для Android — Android Studio и JDK 21, для iPhone — Mac с Xcode и CocoaPods.

```bash
git clone https://github.com/zhuldyztleubekkyzy-arch/--49.git dorama-alem
cd dorama-alem
flutter pub get
```

**Ключи API.** Репозиторий открытый, поэтому ключей в коде нет. Скопируйте шаблон и впишите свои:

```bash
cp secrets.example.json secrets.json
```

```json
{
  "TMDB_KEY": "ключ TMDB — бесплатно: https://www.themoviedb.org/settings/api",
  "GEMINI_KEY": "ключ Gemini для DoramaAI — https://aistudio.google.com/apikey (можно оставить пустым)"
}
```

`secrets.json` в `.gitignore` и в GitHub не попадёт.

**Запуск:**

```bash
flutter run   --dart-define-from-file=secrets.json              # телефон/эмулятор
flutter run   --dart-define-from-file=secrets.json -d chrome    # браузер
flutter build apk --release --dart-define-from-file=secrets.json
flutter build web --release --dart-define-from-file=secrets.json
flutter test                                                    # тесты
```

> Без `TMDB_KEY` каталог дорам не загрузится. Без `GEMINI_KEY` просто выключен чат DoramaAI.

**Свой Firebase (по желанию).** Проект подключён к Firebase `dorama-alem`. Чтобы работать со своей базой: создайте проект в [Firebase Console](https://console.firebase.google.com), включите вход Email/Password и Google, создайте Firestore, опубликуйте `firestore.rules`, замените `android/app/google-services.json`, `ios/Runner/GoogleService-Info.plist` и `lib/config/firebase_web.dart`. Быстрее всего — `flutterfire configure`.

**Публикация веб-версии на Firebase Hosting:**

```bash
flutter build web --release --dart-define-from-file=secrets.json
firebase deploy --only hosting
```

**Сборка в GitHub Actions.** Добавьте в репозиторий *Settings → Secrets and variables → Actions* секреты `TMDB_KEY` и `GEMINI_KEY`. Каждый push в `main` собирает APK и веб-версию; тег `v*` (например, `git tag v2.0.0 && git push --tags`) публикует Release с APK.

---

## 📖 О проекте

**Dorama Alem** («мир дорам», каз.) — кроссплатформенное приложение на Flutter для поиска и просмотра азиатских сериалов. Одна кодовая база работает на Android, iOS и в браузере.

**Задача:** дать зрителю на казахском, русском или английском языке удобный каталог дорам с описаниями, актёрами и трейлерами, и возможность смотреть серии прямо в приложении — бесплатно и без своей инфраструктуры.

**Решение:**

- каталог не хранится у нас, а берётся из **TMDB** — это десятки тысяч дорам с постерами, сезонами, сериями и актёрами, которые обновляются сами;
- своя база (**Firebase Firestore**, бесплатный тариф) хранит только пользовательские данные: аккаунты, избранное, историю, отзывы и ссылки на серии;
- серии воспроизводятся через встроенный плеер **VK Видео**, ссылки добавляют редакторы.

---

## ✨ Возможности

| Раздел | Что умеет |
|---|---|
| **Главная** | Подборки: популярное, новинки, лучшее, по странам; ряд «Можно смотреть в приложении»; «Продолжить просмотр» |
| **Поиск и каталог** | Поиск по названию, каталог по жанрам; анимация, реалити и ток-шоу отфильтрованы |
| **Карточка дорамы** | Постер, описание, рейтинг, жанры, сезоны и серии, актёры, трейлер, «поделиться» |
| **Плеер** | VK Видео во встроенном плеере, кнопки следующей/предыдущей серии, история просмотренных серий |
| **Трейлеры** | YouTube-трейлеры из TMDB |
| **Актёры** | Страница актёра с биографией и фильмографией |
| **Отзывы** | Комментарий и оценка 1–10; удалить может автор или админ |
| **Избранное и история** | Сохраняются в аккаунте и синхронизируются между устройствами |
| **DoramaAI** | Чат на Gemini: советует дорамы, отвечает на вопросы, понимает картинки |
| **Аккаунт** | Вход через Google или email, индикатор надёжности пароля |
| **Языки** | Переключатель KZ / RU / EN; описания из TMDB на выбранном языке, а если перевода нет — автоперевод |
| **Дизайн** | Тёмная «кинотеатральная» тема, анимации, skeleton-загрузка |

---

## 🏗 Архитектура и технологии

```mermaid
flowchart LR
    U[Пользователь<br/>Android · iOS · Web] --> APP[Flutter-приложение]
    APP -->|каталог, актёры, трейлеры| TMDB[(TMDB API)]
    APP -->|вход| AUTH[Firebase Auth<br/>Google · Email]
    APP -->|избранное, история,<br/>отзывы, VK-ссылки, роли| FS[(Cloud Firestore)]
    APP -->|воспроизведение| VK[VK Видео embed]
    APP -->|трейлеры| YT[YouTube]
    APP -->|DoramaAI| GEM[Google Gemini]
```

| Слой | Технологии |
|---|---|
| UI | Flutter 3.50, Material, `flutter_animate`, `shimmer`, `cached_network_image` |
| Данные о дорамах | TMDB REST API (`http`) |
| Аккаунты | Firebase Auth, `google_sign_in` |
| База | Cloud Firestore (тариф Spark) |
| Видео | `webview_flutter` на мобильных, `iframe` в вебе |
| ИИ | Google Gemini API |
| Локализация | своя таблица строк на 3 языка + `shared_preferences` |
| Хостинг веба | Firebase Hosting |
| CI | GitHub Actions: analyze, test, сборка APK и web |

Сервисный слой (`lib/services`) отделён от экранов: `TmdbService` — каталог, `AuthService` — вход и роли, `StoreService` — всё, что хранится в Firestore, `VkVideoRef` — разбор ссылок VK в embed-адрес.

---

## 🔐 База данных и безопасность

```
users/{uid}                     имя, email, role (viewer | editor | admin)
  ├─ favorites/{tvId}           избранное
  └─ history/{episodeKey}       история просмотра
shows/{tvId}                    дорама, к которой добавлены серии
  ├─ episodes/{s_e}             ссылка VK на серию
  └─ comments/{id}              отзыв: uid, text (≤1000), rating 1–10
```

Правила доступа (`firestore.rules`):

- при регистрации пользователь получает роль **viewer** и не может сам её поменять;
- избранное и историю видит и меняет только владелец;
- каталог серий и отзывы читают все, серии пишут только **editor** и **admin**;
- отзыв создаётся только от своего имени, текст и оценка проверяются на сервере;
- ключи TMDB и Gemini не хранятся в репозитории, а передаются при сборке.

**Модель угроз.** Для входа и ролей составлена STRIDE-модель в OWASP Threat Dragon: [`docs/threat-model/dorama-alem-authentication.json`](docs/threat-model/dorama-alem-authentication.json). Открыть: [Threat Dragon](https://www.threatdragon.com) → Open existing model.

> Ключи Firebase в `google-services.json`, `GoogleService-Info.plist` и `firebase_web.dart` — это публичные идентификаторы проекта, а не секреты: доступ к данным защищают правила Firestore.

---

## 👥 Роли и админ-панель

| Роль | Права |
|---|---|
| **viewer** | смотреть, избранное, история, отзывы |
| **editor** | + добавлять ссылки VK на серии |
| **admin** | + управление пользователями и ролями, статистика, удаление любых отзывов |

**Как стать админом:** зарегистрируйтесь в приложении → Firebase Console → Firestore → `users` → ваш документ → поле `role` = `admin`. Роль обновится в приложении сразу.

**Как добавить серии:**

1. Найдите дораму через **Поиск**.
2. У каждой серии есть кнопка **✎** — вставьте ссылку вида `https://vkvideo.ru/video-123_456` или `https://vk.com/video-123_456`.
3. **«Добавить все серии сразу»** — по одной ссылке на строку: 1-я строка — серия 1, 2-я — серия 2 и т. д.
4. Дорама появится на главной в ряду **«Можно смотреть в приложении»**.

Используйте ссылки только на легально опубликованные видео (официальные каналы или собственные загрузки).

---

## ✅ Тестирование и качество

```
$ flutter analyze
No issues found!

$ flutter test
00:00 +7: All tests passed!
```

Тесты (`test/app_test.dart`) проверяют:

- разбор ссылок VK всех форматов (`vkvideo.ru`, `vk.com`, плейлисты, `video_ext.php` с `hash`) и отказ на чужих ссылках;
- что каждая строка интерфейса переведена на все три языка;
- выбор языка запросов к TMDB и формат ключа серии.

Те же проверки автоматически идут в GitHub Actions на каждый push.

---

## 📁 Структура проекта

```
lib/
  main.dart, app.dart          точка входа, Firebase, маршруты
  config/
    app_config.dart            настройки; ключи приходят из secrets.json
    firebase_web.dart          Firebase для веб-версии
  l10n/                        тексты на 3 языках и переключатель языка
  models/models.dart           Drama, Episode, CastMember, Person…
  services/
    tmdb_service.dart          каталог дорам (TMDB)
    auth_service.dart          вход и регистрация, роли
    store_service.dart         Firestore: избранное, история, VK-ссылки, отзывы
    translate_service.dart     перевод описаний
    vk_link.dart               разбор ссылок VK и embed-плеер
  screens/                     home, search, catalog, details, player, actor,
                               favorites, profile, admin, ai, auth, shell
  theme/app_theme.dart         тёмная тема
  widgets/                     общие виджеты, iframe/WebView-обёртка
test/app_test.dart             юнит-тесты
firestore.rules                правила безопасности базы
docs/threat-model/             модель угроз (OWASP Threat Dragon, STRIDE)
firebase.json                  Firebase Hosting + правила
secrets.example.json           шаблон ключей API
.github/workflows/build.yml    CI: тесты и сборка APK/web
```

Объём: ~6 300 строк Dart, 13 экранов.

---

## 🆕 Что изменилось в версии 2.0

| Было (1.0) | Стало (2.0) |
|---|---|
| Supabase (платно) | **Firebase Firestore**, бесплатный тариф Spark |
| Каждую дораму админ добавлял вручную | Каталог из **TMDB**, обновляется сам |
| Серии через пакет `vk_video` | Встроенный плеер **VK Видео**, след./пред. серия, «Продолжить просмотр» |
| — | Трейлеры из TMDB (YouTube) |
| Только казахский | **KZ / RU / EN** |
| Светлый дизайн | Тёмная тема с анимациями |
| Вход только по email | **Google** и email, индикатор надёжности пароля |
| Роль читалась один раз при входе | Роль обновляется сразу после смены админом |
| Только мобильные | + **веб-версия (PWA)** для iPhone без App Store |

---

## 🧭 Ограничения и планы

**Бесплатные лимиты:** Firestore Spark — 1 ГБ, 50 000 чтений и 20 000 записей в день (хватает надолго, т. к. каталог в TMDB); TMDB — около 50 запросов в секунду.

**Известные ограничения:**

- некоторые видео VK запрещают встраивание — тогда есть кнопка «Открыть в браузере»;
- релизный APK подписан debug-ключом; для Google Play нужен свой ключ и его SHA-1 в Firebase;
- iOS-сборка требует Mac с Xcode (минимум iOS 15.0); без Mac используйте веб-версию.

**Планы:** push-уведомления о новых сериях, офлайн-кэш каталога, публикация в Google Play.

---

<div align="center">

Сведения о дорамах предоставлены [TMDB](https://www.themoviedb.org). Приложение не одобрено и не сертифицировано TMDB.

</div>
