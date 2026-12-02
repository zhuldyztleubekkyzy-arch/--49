/// VK Видео сілтемелерімен жұмыс.
///
/// Қолдау көрсетілетін түрлер:
///   https://vkvideo.ru/video-123_456
///   https://vk.com/video-123_456
///   https://vk.com/video?z=video-123_456%2F...
///   https://vk.com/video_ext.php?oid=-123&id=456&hash=abc
class VkVideoRef {
  const VkVideoRef({required this.ownerId, required this.videoId, this.hash});

  final String ownerId;
  final String videoId;
  final String? hash;

  static final _pattern = RegExp(r'video(-?\d+)_(\d+)');

  static VkVideoRef? parse(String? input) {
    if (input == null) return null;
    final text = Uri.decodeFull(input.trim());
    if (text.isEmpty) return null;

    final uri = Uri.tryParse(text);
    if (uri != null && uri.path.contains('video_ext.php')) {
      final oid = uri.queryParameters['oid'];
      final id = uri.queryParameters['id'];
      if (oid != null && id != null && RegExp(r'^-?\d+$').hasMatch(oid) && RegExp(r'^\d+$').hasMatch(id)) {
        return VkVideoRef(ownerId: oid, videoId: id, hash: uri.queryParameters['hash']);
      }
    }

    if (!text.contains('vk.') && !text.contains('vkvideo')) {
      // Тек "video-123_456" жазылса да қабылдаймыз
      if (!text.startsWith('video')) return null;
    }
    final m = _pattern.firstMatch(text);
    if (m == null) return null;
    return VkVideoRef(ownerId: m.group(1)!, videoId: m.group(2)!);
  }

  /// Қосымша ішінде ойнату үшін embed-сілтеме.
  Uri get embedUri => Uri.https('vkvideo.ru', '/video_ext.php', {
    'oid': ownerId,
    'id': videoId,
    if (hash != null && hash!.isNotEmpty) 'hash': hash!,
    'hd': '2',
    'autoplay': '1',
  });

  /// VK қосымшасында / браузерде ашуға арналған сілтеме.
  Uri get pageUri => Uri.parse('https://vkvideo.ru/video${ownerId}_$videoId');
}

/// Дорама атауы бойынша VK Видеодан іздеу сілтемесі.
Uri vkSearchUri(String query) => Uri.https('vk.com', '/video', {'q': query});
