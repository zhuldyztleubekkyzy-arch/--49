/// TMDB деректерінің модельдері.
library;

const _img = 'https://image.tmdb.org/t/p';

String? tmdbImage(String? path, {String size = 'w342'}) => (path == null || path.isEmpty) ? null : '$_img/$size$path';

int _int(dynamic v) => v is int ? v : (v is num ? v.toInt() : int.tryParse('$v') ?? 0);
double _double(dynamic v) => v is num ? v.toDouble() : double.tryParse('$v') ?? 0;
String? _str(dynamic v) => (v is String && v.trim().isNotEmpty) ? v : null;

/// Тізімдегі қысқа дорама карточкасы.
class Drama {
  const Drama({
    required this.id,
    required this.name,
    this.originalName,
    this.overview,
    this.posterPath,
    this.backdropPath,
    this.voteAverage = 0,
    this.firstAirDate,
    this.originCountry = const [],
    this.genreIds = const [],
  });

  final int id;
  final String name;
  final String? originalName;
  final String? overview;
  final String? posterPath;
  final String? backdropPath;
  final double voteAverage;
  final String? firstAirDate;
  final List<String> originCountry;
  final List<int> genreIds;

  String? get poster => tmdbImage(posterPath);
  String? get posterLarge => tmdbImage(posterPath, size: 'w500');
  String? get backdrop => tmdbImage(backdropPath, size: 'w1280');
  String? get year => (firstAirDate != null && firstAirDate!.length >= 4) ? firstAirDate!.substring(0, 4) : null;

  factory Drama.fromTmdb(Map<String, dynamic> j) => Drama(
    id: _int(j['id']),
    name: _str(j['name']) ?? _str(j['original_name']) ?? '—',
    originalName: _str(j['original_name']),
    overview: _str(j['overview']),
    posterPath: _str(j['poster_path']),
    backdropPath: _str(j['backdrop_path']),
    voteAverage: _double(j['vote_average']),
    firstAirDate: _str(j['first_air_date']),
    originCountry: List<String>.from(j['origin_country'] ?? const []),
    genreIds: List<int>.from((j['genre_ids'] ?? const []).map(_int)),
  );

  /// Firestore-дағы қысқа көшірмеден (таңдаулы, тарих, сілтемесі бар дорамалар).
  factory Drama.fromStore(Map<String, dynamic> j) => Drama(
    id: _int(j['tvId']),
    name: _str(j['name']) ?? '—',
    posterPath: _str(j['posterPath']),
    backdropPath: _str(j['backdropPath']),
    voteAverage: _double(j['voteAverage']),
    firstAirDate: _str(j['firstAirDate']),
  );

  Map<String, dynamic> toStore() => {
    'tvId': id,
    'name': name,
    'posterPath': posterPath,
    'backdropPath': backdropPath,
    'voteAverage': voteAverage,
    'firstAirDate': firstAirDate,
  };
}

class Genre {
  const Genre(this.id, this.name);
  final int id;
  final String name;
}

class CastMember {
  const CastMember({required this.id, required this.name, this.character, this.profilePath});
  final int id;
  final String name;
  final String? character;
  final String? profilePath;
  String? get photo => tmdbImage(profilePath, size: 'w185');

  factory CastMember.fromTmdb(Map<String, dynamic> j) {
    final roles = j['roles'];
    String? character = _str(j['character']);
    if (character == null && roles is List && roles.isNotEmpty) {
      character = _str((roles.first as Map)['character']);
    }
    return CastMember(
      id: _int(j['id']),
      name: _str(j['name']) ?? '—',
      character: character,
      profilePath: _str(j['profile_path']),
    );
  }
}

class SeasonInfo {
  const SeasonInfo({required this.number, required this.name, required this.episodeCount, this.posterPath});
  final int number;
  final String name;
  final int episodeCount;
  final String? posterPath;
}

class Video {
  const Video({required this.key, required this.name, required this.type, required this.site});
  final String key;
  final String name;
  final String type;
  final String site;
  bool get isYoutube => site == 'YouTube';
}

class DramaDetails {
  const DramaDetails({
    required this.drama,
    required this.genres,
    required this.seasons,
    required this.cast,
    required this.videos,
    required this.similar,
    this.status,
    this.episodeRunTime,
    this.numberOfEpisodes = 0,
    this.tagline,
  });

  final Drama drama;
  final List<Genre> genres;
  final List<SeasonInfo> seasons;
  final List<CastMember> cast;
  final List<Video> videos;
  final List<Drama> similar;
  final String? status;
  final int? episodeRunTime;
  final int numberOfEpisodes;
  final String? tagline;

  bool get isEnded => status == 'Ended' || status == 'Canceled';

  /// Ең жақсы трейлер: алдымен ресми YouTube трейлер, кейін тизер.
  Video? get trailer {
    final yt = videos.where((v) => v.isYoutube).toList();
    for (final type in ['Trailer', 'Teaser', 'Opening Credits', 'Clip']) {
      final found = yt.where((v) => v.type == type);
      if (found.isNotEmpty) return found.first;
    }
    return yt.isEmpty ? null : yt.first;
  }
}

class Episode {
  const Episode({
    required this.season,
    required this.number,
    required this.name,
    this.overview,
    this.stillPath,
    this.runtime,
    this.airDate,
  });

  final int season;
  final int number;
  final String name;
  final String? overview;
  final String? stillPath;
  final int? runtime;
  final String? airDate;

  String? get still => tmdbImage(stillPath, size: 'w300');
  String get key => episodeKey(season, number);

  factory Episode.fromTmdb(Map<String, dynamic> j) => Episode(
    season: _int(j['season_number']),
    number: _int(j['episode_number']),
    name: _str(j['name']) ?? '',
    overview: _str(j['overview']),
    stillPath: _str(j['still_path']),
    runtime: j['runtime'] == null ? null : _int(j['runtime']),
    airDate: _str(j['air_date']),
  );
}

String episodeKey(int season, int episode) => 's${season}e$episode';

class Person {
  const Person({
    required this.id,
    required this.name,
    this.biography,
    this.birthday,
    this.placeOfBirth,
    this.profilePath,
    this.credits = const [],
  });

  final int id;
  final String name;
  final String? biography;
  final String? birthday;
  final String? placeOfBirth;
  final String? profilePath;
  final List<Drama> credits;

  String? get photo => tmdbImage(profilePath, size: 'h632');
}

/// Әр бөлікті қауіпсіз оқу үшін көмекші.
List<Map<String, dynamic>> jsonList(dynamic v) =>
    v is List ? v.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList() : const [];

int asInt(dynamic v) => _int(v);
double asDouble(dynamic v) => _double(v);
String? asStr(dynamic v) => _str(v);
