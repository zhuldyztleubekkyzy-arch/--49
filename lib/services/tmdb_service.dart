import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/app_config.dart';
import '../models/models.dart';

class TmdbException implements Exception {
  TmdbException(this.message);
  final String message;
  @override
  String toString() => 'TmdbException: $message';
}

class PagedDramas {
  const PagedDramas(this.items, this.page, this.totalPages);
  final List<Drama> items;
  final int page;
  final int totalPages;
  bool get hasMore => page < totalPages;
}

/// Дорамалар каталогы — TMDB (The Movie Database) тегін API.
/// Мыңдаған корей, қытай, жапон, тай, тайвань дорамаларын автоматты түрде береді.
class TmdbService {
  TmdbService._();
  static final TmdbService instance = TmdbService._();

  static const _host = 'api.themoviedb.org';
  final _client = http.Client();
  final Map<String, _CacheEntry> _cache = {};
  final Map<String, List<Genre>> _genres = {};

  bool get _isBearer => AppConfig.tmdbKey.length > 40;

  Future<Map<String, dynamic>> _get(
    String path,
    Map<String, String> params, {
    Duration ttl = const Duration(minutes: 30),
  }) async {
    if (!AppConfig.hasTmdbKey) throw TmdbException('TMDB key missing');
    final query = {...params};
    if (!_isBearer) query['api_key'] = AppConfig.tmdbKey;
    final uri = Uri.https(_host, '/3$path', query);
    final cacheKey = uri.toString();
    final cached = _cache[cacheKey];
    if (cached != null && cached.expires.isAfter(DateTime.now())) return cached.data;

    final res = await _client
        .get(
          uri,
          headers: {'accept': 'application/json', if (_isBearer) 'Authorization': 'Bearer ${AppConfig.tmdbKey}'},
        )
        .timeout(const Duration(seconds: 20));
    if (res.statusCode != 200) {
      throw TmdbException('HTTP ${res.statusCode}');
    }
    final data = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
    final lang = params['language'];
    if (lang != null && !lang.startsWith('en')) await _fillFromEnglish(path, params, data, ttl);
    if (_cache.length > 300) _cache.clear();
    _cache[cacheKey] = _CacheEntry(data, DateTime.now().add(ttl));
    return data;
  }

  // ---------------- Аудармасы жоқ дорамалар ----------------
  // TMDB-де көп дорамада орысша (қазақша да) атау мен сипаттама жоқ: онда корейше/жапонша атау
  // және бос сипаттама келеді. Мұндай жағдайда ағылшынша нұсқасын қоямыз.

  static final _asianScript = RegExp(r'[\u0E00-\u0E7F\u3040-\u30FF\u3400-\u9FFF\uAC00-\uD7AF]');

  static bool _untranslatedName(Map<String, dynamic> m) {
    final name = asStr(m['name']);
    return name == null || name.isEmpty || _asianScript.hasMatch(name);
  }

  static bool _needsEnglish(Map<String, dynamic> m) {
    final overview = asStr(m['overview']);
    return _untranslatedName(m) || overview == null || overview.isEmpty;
  }

  /// Жауаптағы барлық сериал объектілері (original_name өрісі барлары).
  static void _collectShows(Object? node, List<Map<String, dynamic>> out) {
    if (node is Map<String, dynamic>) {
      if (node.containsKey('original_name') && node['id'] != null) out.add(node);
      for (final v in node.values) {
        if (v is Map || v is List) _collectShows(v, out);
      }
    } else if (node is List) {
      for (final v in node) {
        _collectShows(v, out);
      }
    }
  }

  Future<void> _fillFromEnglish(
    String path,
    Map<String, String> params,
    Map<String, dynamic> data,
    Duration ttl,
  ) async {
    final shows = <Map<String, dynamic>>[];
    _collectShows(data, shows);
    final missing = shows.where(_needsEnglish).toList();
    if (missing.isEmpty) return;
    try {
      final en = await _get(path, {...params, 'language': 'en-US'}, ttl: ttl);
      final enShows = <Map<String, dynamic>>[];
      _collectShows(en, enShows);
      final byId = {for (final m in enShows) asInt(m['id']): m};
      for (final m in missing) {
        final e = byId[asInt(m['id'])];
        if (e == null) continue;
        if (_untranslatedName(m) && !_untranslatedName(e)) m['name'] = e['name'];
        final overview = asStr(m['overview']);
        final enOverview = asStr(e['overview']);
        if ((overview == null || overview.isEmpty) && enOverview != null && enOverview.isNotEmpty) {
          m['overview'] = enOverview;
        }
      }
    } catch (_) {
      // Ағылшынша нұсқа келмесе — бар деректі көрсетеміз
    }
  }

  PagedDramas _paged(Map<String, dynamic> data, {bool filterAsian = false}) {
    var items = jsonList(data['results']).map(Drama.fromTmdb).toList();
    if (filterAsian) items = items.where(_isDrama).toList();
    return PagedDramas(items, asInt(data['page']), asInt(data['total_pages']).clamp(1, 500));
  }

  static const _excluded = {16, 10764, 10767, 10763, 10762};

  bool _isDrama(Drama d) {
    if (d.genreIds.any(_excluded.contains)) return false;
    if (d.originCountry.isEmpty) return true;
    return d.originCountry.any(AppConfig.dramaCountries.contains);
  }

  String _date(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  /// Негізгі каталог сұрауы.
  Future<PagedDramas> discover({
    required String language,
    List<String>? countries,
    int? genreId,
    String sortBy = 'popularity.desc',
    int page = 1,
    bool airingNow = false,
  }) async {
    final now = DateTime.now();
    final params = <String, String>{
      'language': language,
      'sort_by': sortBy,
      'page': '$page',
      'with_origin_country': (countries ?? AppConfig.dramaCountries).join('|'),
      'without_genres': AppConfig.excludedGenres,
      'include_adult': 'false',
      'include_null_first_air_dates': 'false',
    };
    if (genreId != null) params['with_genres'] = '$genreId';
    if (sortBy.startsWith('vote_average')) params['vote_count.gte'] = '150';
    if (sortBy.startsWith('first_air_date')) {
      params['first_air_date.lte'] = _date(now);
      params['vote_count.gte'] = '5';
    }
    if (airingNow) {
      params['air_date.gte'] = _date(now.subtract(const Duration(days: 7)));
      params['air_date.lte'] = _date(now.add(const Duration(days: 7)));
    }
    return _paged(await _get('/discover/tv', params));
  }

  /// Апта трендтері (тек азиялық дорамалар).
  Future<List<Drama>> trending(String language) async {
    final data = await _get('/trending/tv/week', {'language': language});
    final page1 = _paged(data, filterAsian: true).items.where((d) => d.originCountry.isNotEmpty).toList();
    if (page1.length >= 6) return page1;
    final data2 = await _get('/trending/tv/week', {'language': language, 'page': '2'});
    final more = _paged(data2, filterAsian: true).items.where((d) => d.originCountry.isNotEmpty);
    final all = [...page1, ...more];
    if (all.length >= 6) return all;
    // Трендте аз болса — соңғы жылдың танымал дорамалары
    final since = DateTime.now().subtract(const Duration(days: 365));
    final fallback = await _get('/discover/tv', {
      'language': language,
      'sort_by': 'popularity.desc',
      'with_origin_country': AppConfig.dramaCountries.join('|'),
      'without_genres': AppConfig.excludedGenres,
      'first_air_date.gte': _date(since),
    });
    return _paged(fallback).items;
  }

  Future<PagedDramas> search(String query, {required String language, int page = 1}) async {
    final data = await _get('/search/tv', {
      'query': query,
      'language': language,
      'page': '$page',
      'include_adult': 'false',
    }, ttl: const Duration(minutes: 10));
    return _paged(data, filterAsian: true);
  }

  Future<List<Genre>> genres(String language) async {
    final cached = _genres[language];
    if (cached != null) return cached;
    final data = await _get('/genre/tv/list', {'language': language}, ttl: const Duration(days: 1));
    final list = jsonList(data['genres'])
        .map((g) => Genre(asInt(g['id']), asStr(g['name']) ?? ''))
        .where((g) => !_excluded.contains(g.id) && g.id != 10766 && g.name.isNotEmpty)
        .toList();
    _genres[language] = list;
    return list;
  }

  Future<DramaDetails> details(int id, {required String language}) async {
    final data = await _get('/tv/$id', {
      'language': language,
      'append_to_response': 'aggregate_credits,videos,recommendations,similar',
      'include_video_language': '${language.substring(0, 2)},en,ko,zh,ja,th,null',
    });

    final drama = Drama.fromTmdb({...data, 'genre_ids': jsonList(data['genres']).map((g) => g['id']).toList()});
    final genres = jsonList(data['genres']).map((g) => Genre(asInt(g['id']), asStr(g['name']) ?? '')).toList();
    final seasons = jsonList(data['seasons'])
        .map(
          (s) => SeasonInfo(
            number: asInt(s['season_number']),
            name: asStr(s['name']) ?? '',
            episodeCount: asInt(s['episode_count']),
            posterPath: asStr(s['poster_path']),
          ),
        )
        .where((s) => s.episodeCount > 0)
        .toList();
    // 0-маусым (арнайы шығарылымдар) соңында болсын
    seasons.sort((a, b) {
      if (a.number == 0) return 1;
      if (b.number == 0) return -1;
      return a.number.compareTo(b.number);
    });

    final credits = data['aggregate_credits'];
    final cast = jsonList(credits is Map ? credits['cast'] : null).take(20).map(CastMember.fromTmdb).toList();

    final videosMap = data['videos'];
    final videos = jsonList(videosMap is Map ? videosMap['results'] : null)
        .map(
          (v) => Video(
            key: asStr(v['key']) ?? '',
            name: asStr(v['name']) ?? '',
            type: asStr(v['type']) ?? '',
            site: asStr(v['site']) ?? '',
          ),
        )
        .where((v) => v.key.isNotEmpty)
        .toList();

    List<Drama> listOf(String key) {
      final m = data[key];
      return jsonList(m is Map ? m['results'] : null).map(Drama.fromTmdb).where(_isDrama).toList();
    }

    var similar = listOf('recommendations');
    if (similar.length < 6) {
      final ids = similar.map((d) => d.id).toSet();
      similar = [...similar, ...listOf('similar').where((d) => !ids.contains(d.id))];
    }

    final runTimes = data['episode_run_time'];
    return DramaDetails(
      drama: drama,
      genres: genres,
      seasons: seasons,
      cast: cast,
      videos: videos,
      similar: similar.where((d) => d.posterPath != null).toList(),
      status: asStr(data['status']),
      episodeRunTime: (runTimes is List && runTimes.isNotEmpty) ? asInt(runTimes.first) : null,
      numberOfEpisodes: asInt(data['number_of_episodes']),
      tagline: asStr(data['tagline']),
    );
  }

  Future<List<Episode>> season(int tvId, int seasonNumber, {required String language}) async {
    final data = await _get('/tv/$tvId/season/$seasonNumber', {'language': language});
    return jsonList(data['episodes']).map(Episode.fromTmdb).toList();
  }

  Future<Person> person(int id, {required String language}) async {
    final data = await _get('/person/$id', {'language': language, 'append_to_response': 'tv_credits'});
    var bio = asStr(data['biography']);
    if (bio == null && !language.startsWith('en')) {
      // Аударма жоқ болса — ағылшынша өмірбаян
      final en = await _get('/person/$id', {'language': 'en-US'});
      bio = asStr(en['biography']);
    }
    final tv = data['tv_credits'];
    final seen = <int>{};
    final credits =
        jsonList(tv is Map ? tv['cast'] : null)
            .map(Drama.fromTmdb)
            .where((d) => !d.genreIds.any(_excluded.contains) && d.posterPath != null)
            .where((d) => seen.add(d.id))
            .toList()
          ..sort((a, b) => (b.firstAirDate ?? '').compareTo(a.firstAirDate ?? ''));
    return Person(
      id: asInt(data['id']),
      name: asStr(data['name']) ?? '—',
      biography: bio,
      birthday: asStr(data['birthday']),
      placeOfBirth: asStr(data['place_of_birth']),
      profilePath: asStr(data['profile_path']),
      credits: credits,
    );
  }
}

class _CacheEntry {
  _CacheEntry(this.data, this.expires);
  final Map<String, dynamic> data;
  final DateTime expires;
}
