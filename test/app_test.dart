import 'package:dorama_alem/l10n/strings.dart';
import 'package:dorama_alem/models/models.dart';
import 'package:dorama_alem/services/vk_link.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('VkVideoRef', () {
    test('vkvideo.ru сілтемесі', () {
      final r = VkVideoRef.parse('https://vkvideo.ru/video-12345_67890')!;
      expect(r.ownerId, '-12345');
      expect(r.videoId, '67890');
      expect(r.embedUri.toString(), contains('oid=-12345'));
      expect(r.embedUri.toString(), contains('id=67890'));
    });

    test('vk.com плейлист ішіндегі сілтеме', () {
      final r = VkVideoRef.parse('https://vk.com/video?z=video-1_2%2Fpl_cat_trends')!;
      expect(r.ownerId, '-1');
      expect(r.videoId, '2');
    });

    test('video_ext.php hash сақталады', () {
      final r = VkVideoRef.parse('https://vk.com/video_ext.php?oid=-5&id=6&hash=abc')!;
      expect(r.hash, 'abc');
      expect(r.embedUri.queryParameters['hash'], 'abc');
    });

    test('VK емес сілтеме қабылданбайды', () {
      expect(VkVideoRef.parse('https://youtube.com/watch?v=x'), isNull);
      expect(VkVideoRef.parse(''), isNull);
      expect(VkVideoRef.parse(null), isNull);
    });
  });

  test('Барлық мәтіндер үш тілде бар', () {
    expect(S.missingTranslations(), isEmpty);
  });

  test('TMDB тілі', () {
    expect(S('kk').tmdbLanguage, 'ru-RU');
    expect(S('ru').tmdbLanguage, 'ru-RU');
    expect(S('en').tmdbLanguage, 'en-US');
  });

  test('Серия кілті', () {
    expect(episodeKey(1, 5), 's1e5');
  });
}
