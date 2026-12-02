import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../config/app_config.dart';
import '../../l10n/strings.dart';
import '../../models/models.dart';
import '../../services/tmdb_service.dart';
import '../../widgets/common.dart';
import '../catalog/catalog_screen.dart';

/// Атауы бойынша іздеу + ел / жанр / сұрыптау сүзгілері.
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _controller = TextEditingController();
  Timer? _debounce;
  String _query = '';
  String? _country;
  int? _genre;
  String _sort = 'popularity.desc';
  Future<List<Genre>>? _genres;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _genres ??= TmdbService.instance.genres(S.of(context).tmdbLanguage).catchError((_) => <Genre>[]);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    setState(() {});
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 450), () {
      if (mounted) setState(() => _query = value.trim());
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final lang = s.tmdbLanguage;
    if (!AppConfig.hasTmdbKey) {
      return Scaffold(
        body: MessageView(icon: Icons.key_off_rounded, title: s.tmdbMissing),
      );
    }

    final searching = _query.length >= 2;
    final gridKey = ValueKey(searching ? 'q:$_query' : 'f:$_country:$_genre:$_sort');

    return Scaffold(
      appBar: AppBar(title: Text(s.search)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: TextField(
              controller: _controller,
              onChanged: _onChanged,
              textInputAction: TextInputAction.search,
              onSubmitted: (v) => setState(() => _query = v.trim()),
              decoration: InputDecoration(
                hintText: s.searchHint,
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _controller.text.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () {
                          _controller.clear();
                          setState(() => _query = '');
                        },
                      ),
              ),
            ),
          ),
          if (!searching) _buildFilters(s),
          Expanded(
            child: PagedDramaGrid(
              key: gridKey,
              loader: searching
                  ? (page) => TmdbService.instance.search(_query, language: lang, page: page)
                  : (page) => TmdbService.instance.discover(
                      language: lang,
                      countries: _country == null ? null : [_country!],
                      genreId: _genre,
                      sortBy: _sort,
                      page: page,
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilters(S s) {
    final sorts = {
      'popularity.desc': s.sortPopular,
      'vote_average.desc': s.sortRating,
      'first_air_date.desc': s.sortNew,
    };
    return Column(
      children: [
        SizedBox(
          height: 40,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              _chip(s.allCountries, _country == null, () => setState(() => _country = null)),
              for (final c in AppConfig.dramaCountries)
                _chip(s.countryName(c), _country == c, () => setState(() => _country = c)),
            ],
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 40,
          child: FutureBuilder<List<Genre>>(
            future: _genres,
            builder: (_, snap) => ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                PopupMenuButton<String>(
                  initialValue: _sort,
                  onSelected: (v) => setState(() => _sort = v),
                  itemBuilder: (_) => [
                    for (final e in sorts.entries) PopupMenuItem(value: e.key, child: Text(e.value)),
                  ],
                  child: Chip(avatar: const Icon(Icons.sort, size: 18), label: Text(sorts[_sort]!)),
                ),
                const SizedBox(width: 8),
                _chip(s.allGenres, _genre == null, () => setState(() => _genre = null)),
                for (final g in snap.data ?? const <Genre>[])
                  _chip(g.name, _genre == g.id, () => setState(() => _genre = g.id)),
              ],
            ),
          ),
        ),
        const SizedBox(height: 4),
      ],
    );
  }

  Widget _chip(String label, bool selected, VoidCallback onTap) => Padding(
    padding: const EdgeInsets.only(right: 8),
    child: ChoiceChip(label: Text(label), selected: selected, onSelected: (_) => onTap()),
  );
}
