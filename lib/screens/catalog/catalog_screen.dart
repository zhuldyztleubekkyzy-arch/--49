import 'package:material_ui/material_ui.dart';

import '../../l10n/strings.dart';
import '../../models/models.dart';
import '../../services/tmdb_service.dart';
import '../../widgets/common.dart';

/// Шексіз жүктелетін дорамалар торы («Барлығы» батырмасынан).
class CatalogScreen extends StatelessWidget {
  const CatalogScreen({
    super.key,
    required this.title,
    this.countries,
    this.genreId,
    this.sortBy = 'popularity.desc',
    this.airingNow = false,
  });

  final String title;
  final List<String>? countries;
  final int? genreId;
  final String sortBy;
  final bool airingNow;

  @override
  Widget build(BuildContext context) {
    final lang = S.of(context).tmdbLanguage;
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: PagedDramaGrid(
        loader: (page) => TmdbService.instance.discover(
          language: lang,
          countries: countries,
          genreId: genreId,
          sortBy: sortBy,
          airingNow: airingNow,
          page: page,
        ),
      ),
    );
  }
}

/// Беттеп жүктейтін тор — каталог пен іздеуде ортақ.
class PagedDramaGrid extends StatefulWidget {
  const PagedDramaGrid({super.key, required this.loader, this.padding});
  final Future<PagedDramas> Function(int page) loader;
  final EdgeInsets? padding;

  @override
  State<PagedDramaGrid> createState() => _PagedDramaGridState();
}

class _PagedDramaGridState extends State<PagedDramaGrid> {
  final _scroll = ScrollController();
  final List<Drama> _items = [];
  final Set<int> _ids = {};
  int _page = 0;
  bool _hasMore = true;
  bool _loading = false;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      if (_scroll.position.pixels > _scroll.position.maxScrollExtent - 600) _loadMore();
    });
    _loadMore();
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _loadMore() async {
    if (_loading || !_hasMore) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await widget.loader(_page + 1);
      if (!mounted) return;
      setState(() {
        _page = result.page == 0 ? _page + 1 : result.page;
        _hasMore = result.hasMore;
        for (final d in result.items) {
          if (_ids.add(d.id)) _items.add(d);
        }
        _loading = false;
      });
      // Сүзгіден кейін бет бос болып қалса — келесісін жүктейміз
      if (_items.length < 12 && _hasMore && _page < 5) _loadMore();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    if (_items.isEmpty) {
      if (_error != null) {
        return ErrorRetry(onRetry: _loadMore);
      }
      if (_loading || _hasMore) return const Center(child: CircularProgressIndicator());
      return MessageView(icon: Icons.search_off_rounded, title: s.noResults);
    }
    return DramaGrid(
      controller: _scroll,
      dramas: _items,
      padding: widget.padding,
      footer: Padding(
        padding: const EdgeInsets.only(bottom: 24),
        child: Center(
          child: _error != null
              ? TextButton.icon(onPressed: _loadMore, icon: const Icon(Icons.refresh), label: Text(s.retry))
              : _hasMore
              ? const CircularProgressIndicator()
              : const SizedBox.shrink(),
        ),
      ),
    );
  }
}
