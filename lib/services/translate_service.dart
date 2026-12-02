import 'dart:convert';

import 'package:http/http.dart' as http;

/// TMDB-де аудармасы жоқ мәтіндерді (актер өмірбаяны, дорама сипаттамасы) қосымша тіліне аудару.
/// Тегін, кілтсіз: алдымен Google Translate, болмаса — MyMemory.
/// Аудару сәтсіз болса, бастапқы мәтін көрсетіледі.
class TranslateService {
  TranslateService._();
  static final TranslateService instance = TranslateService._();

  final _client = http.Client();
  final Map<String, Future<String>> _cache = {};

  static final _cyrillic = RegExp('[А-Яа-яЁё]');
  static final _kazakh = RegExp('[ӘәҒғҚқҢңӨөҰұҮүҺһІі]');

  /// Мәтін [lang] тілінде емес сияқты ма (kk / ru).
  static bool needsTranslation(String text, String lang) {
    if (text.trim().isEmpty) return false;
    return switch (lang) {
      'ru' => !_cyrillic.hasMatch(text),
      'kk' => !_kazakh.hasMatch(text),
      _ => false,
    };
  }

  /// [text]-ті [lang] тіліне аударады (kk / ru). Ағылшын тілі үшін өзгеріссіз.
  Future<String> toLanguage(String text, String lang) {
    if (!needsTranslation(text, lang)) return Future.value(text);
    final key = '$lang|$text';
    return _cache[key] ??= _translate(text, lang).then((v) {
      if (v == text) _cache.remove(key); // сәтсіз болса, кейін қайта тырысамыз
      return v;
    });
  }

  Future<String> _translate(String text, String lang) async {
    final paragraphs = <String>[];
    for (final paragraph in text.split(RegExp(r'\n\s*\n?')).where((p) => p.trim().isNotEmpty)) {
      final parts = <String>[];
      for (final chunk in _chunks(paragraph.trim(), 450)) {
        final translated = await _google(chunk, lang) ?? await _myMemory(chunk, lang);
        if (translated == null) return text;
        parts.add(translated.trim());
      }
      paragraphs.add(parts.join(' '));
    }
    return paragraphs.join('\n\n');
  }

  /// Абзацты сөйлем шекарасы бойынша [max] таңбаға дейінгі бөліктерге бөлу
  /// (MyMemory бір сұрауда ~500 таңбаға дейін қабылдайды).
  static List<String> _chunks(String paragraph, int max) {
    final parts = <String>[];
    var current = '';
    for (var sentence in paragraph.split(RegExp(r'(?<=[.!?。])\s+'))) {
      while (sentence.length > max) {
        if (current.isNotEmpty) {
          parts.add(current);
          current = '';
        }
        parts.add(sentence.substring(0, max));
        sentence = sentence.substring(max);
      }
      if (current.isNotEmpty && current.length + sentence.length + 1 > max) {
        parts.add(current);
        current = '';
      }
      current = current.isEmpty ? sentence : '$current $sentence';
    }
    if (current.isNotEmpty) parts.add(current);
    return parts;
  }

  Future<String?> _google(String text, String lang) async {
    try {
      final uri = Uri.https('translate.googleapis.com', '/translate_a/single', {
        'client': 'gtx',
        'sl': 'auto',
        'tl': lang,
        'dt': 't',
        'q': text,
      });
      final res = await _client.get(uri).timeout(const Duration(seconds: 12));
      if (res.statusCode != 200) return null;
      final data = jsonDecode(utf8.decode(res.bodyBytes));
      if (data is! List || data.isEmpty || data[0] is! List) return null;
      final result = (data[0] as List).map((s) => s is List && s.isNotEmpty ? '${s[0] ?? ''}' : '').join();
      return result.trim().isEmpty ? null : result;
    } catch (_) {
      return null;
    }
  }

  Future<String?> _myMemory(String text, String lang) async {
    try {
      final source = _cyrillic.hasMatch(text) ? 'ru' : 'en';
      final uri = Uri.https('api.mymemory.translated.net', '/get', {'q': text, 'langpair': '$source|$lang'});
      final res = await _client.get(uri).timeout(const Duration(seconds: 15));
      if (res.statusCode != 200) return null;
      final data = jsonDecode(utf8.decode(res.bodyBytes));
      if (data is! Map || data['responseStatus'] != 200 || data['quotaFinished'] == true) return null;
      final result = (data['responseData'] as Map?)?['translatedText'];
      if (result is! String || result.trim().isEmpty || result.startsWith('MYMEMORY WARNING')) return null;
      return result;
    } catch (_) {
      return null;
    }
  }
}
