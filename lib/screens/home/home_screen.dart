import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../config/app_config.dart';
import '../../l10n/strings.dart';
import '../../models/models.dart';
import '../../services/store_service.dart';
import '../../services/tmdb_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import '../ai/ai_chat_screen.dart';
import '../catalog/catalog_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _tmdb = TmdbService.instance;
  final _store = StoreService.instance;
  int _refresh = 0;

  void _openCatalog(
    String title, {
    List<String>? countries,
    String sortBy = 'popularity.desc',
    bool airingNow = false,
  }) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => CatalogScreen(title: title, countries: countries, sortBy: sortBy, airingNow: airingNow),
      ),
    );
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

    Widget row(String title, Future<List<Drama>> Function() load, {VoidCallback? onSeeAll}) =>
        FutureDramaRow(key: ValueKey('$title-$_refresh'), title: title, load: load, onSeeAll: onSeeAll);

    Future<List<Drama>> byCountry(String c) async => (await _tmdb.discover(language: lang, countries: [c])).items;

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () async => setState(() => _refresh++),
        child: CustomScrollView(
          slivers: [
            SliverAppBar(
              floating: true,
              snap: true,
              backgroundColor: AppColors.background.withValues(alpha: 0.92),
              title: ShaderMask(
                shaderCallback: (r) => AppColors.brandGradient.createShader(r),
                child: const Text(
                  'Dorama Alem',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: Colors.white),
                ),
              ).animate().fadeIn(duration: 500.ms).slideX(begin: -0.2),
              actions: [
                IconButton(
                  tooltip: s.aiAssistant,
                  icon: const Icon(Icons.auto_awesome)
                      .animate(onPlay: (c) => c.repeat(reverse: true))
                      .rotate(begin: -0.04, end: 0.04, duration: 1500.ms)
                      .tint(color: AppColors.primary, begin: 0, end: 0.6, duration: 1500.ms),
                  onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AiChatScreen())),
                ),
              ],
            ),
            SliverToBoxAdapter(
              child: _HeroCarousel(key: ValueKey('hero-$_refresh'), language: lang),
            ),
            SliverToBoxAdapter(
              child: StreamBuilder<List<HistoryItem>>(
                stream: _store.history(),
                builder: (_, snap) {
                  final items = snap.data ?? const [];
                  return DramaRow(
                    title: s.continueWatching,
                    dramas: items.map((h) => h.drama).toList(),
                    subtitleBuilder: (d) {
                      final h = items.firstWhere((h) => h.drama.id == d.id);
                      return s.episodeShort(h.season, h.episode);
                    },
                  );
                },
              ),
            ),
            SliverToBoxAdapter(
              child: StreamBuilder<List<Drama>>(
                stream: _store.showsWithLinks(),
                builder: (_, snap) => DramaRow(
                  title: s.availableNow,
                  dramas: snap.data ?? const [],
                  badgeBuilder: (_) => Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
                    child: const Icon(Icons.play_arrow_rounded, size: 16, color: Colors.white),
                  ),
                ),
              ),
            ),
            SliverList.list(
              children: [
                row(
                  s.airingNow,
                  () async => (await _tmdb.discover(language: lang, airingNow: true)).items,
                  onSeeAll: () => _openCatalog(s.airingNow, airingNow: true),
                ),
                row(s.korean, () => byCountry('KR'), onSeeAll: () => _openCatalog(s.korean, countries: ['KR'])),
                row(s.chinese, () => byCountry('CN'), onSeeAll: () => _openCatalog(s.chinese, countries: ['CN'])),
                row(
                  s.topRated,
                  () async => (await _tmdb.discover(language: lang, sortBy: 'vote_average.desc')).items,
                  onSeeAll: () => _openCatalog(s.topRated, sortBy: 'vote_average.desc'),
                ),
                row(s.japanese, () => byCountry('JP'), onSeeAll: () => _openCatalog(s.japanese, countries: ['JP'])),
                row(s.thai, () => byCountry('TH'), onSeeAll: () => _openCatalog(s.thai, countries: ['TH'])),
                row(s.taiwanese, () => byCountry('TW'), onSeeAll: () => _openCatalog(s.taiwanese, countries: ['TW'])),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 28, 16, 24),
                  child: Text(
                    s.tmdbNotice,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Үлкен баннер: апта трендтері, өздігінен ауысады.
class _HeroCarousel extends StatefulWidget {
  const _HeroCarousel({super.key, required this.language});
  final String language;

  @override
  State<_HeroCarousel> createState() => _HeroCarouselState();
}

class _HeroCarouselState extends State<_HeroCarousel> {
  late final Future<List<Drama>> _future = TmdbService.instance
      .trending(widget.language)
      .then((l) => l.where((d) => d.backdropPath != null).take(8).toList());
  final _controller = PageController();
  Timer? _timer;
  int _page = 0;

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _startTimer(int count) {
    _timer ??= Timer.periodic(const Duration(seconds: 6), (_) {
      if (!_controller.hasClients || count < 2) return;
      _controller.animateToPage(
        (_page + 1) % count,
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeOutCubic,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.sizeOf(context).width * 0.62 + 90;
    return FutureBuilder<List<Drama>>(
      future: _future,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: ShimmerBox(height: height - 20, radius: 20),
          );
        }
        final items = snap.data ?? const [];
        if (items.isEmpty) return const SizedBox.shrink();
        _startTimer(items.length);
        return Column(
          children: [
            SizedBox(
              height: height - 20,
              child: PageView.builder(
                controller: _controller,
                itemCount: items.length,
                onPageChanged: (i) => setState(() => _page = i),
                itemBuilder: (_, i) => _HeroCard(drama: items[i]),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < items.length; i++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: i == _page ? 18 : 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: i == _page ? AppColors.primary : AppColors.surfaceHigh,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({required this.drama});
  final Drama drama;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: GestureDetector(
        onTap: () => openDrama(context, drama),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Ken Burns: фон баяу үлкейіп-кішірейеді
              NetImage(drama.backdrop)
                  .animate(onPlay: (c) => c.repeat(reverse: true))
                  .scaleXY(begin: 1, end: 1.12, duration: 9.seconds, curve: Curves.easeInOut),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.transparent, Color(0x99000000), Color(0xF20B0B12)],
                    stops: [0.3, 0.65, 1],
                  ),
                ),
              ),
              Positioned(
                left: 16,
                right: 16,
                bottom: 16,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      drama.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, height: 1.1),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        RatingBadge(drama.voteAverage),
                        if (drama.year != null) ...[
                          const SizedBox(width: 8),
                          Text(drama.year!, style: const TextStyle(color: AppColors.textMuted)),
                        ],
                        if (drama.originCountry.isNotEmpty) ...[
                          const Text('  •  ', style: TextStyle(color: AppColors.textMuted)),
                          Text(
                            s.countryName(drama.originCountry.first),
                            style: const TextStyle(color: AppColors.textMuted),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 42,
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(minimumSize: const Size(0, 42)),
                        onPressed: () => openDrama(context, drama),
                        icon: const Icon(Icons.play_arrow_rounded),
                        label: Text(s.watch),
                      ),
                    ),
                  ].animate(interval: 90.ms).fadeIn(duration: 400.ms).slideY(begin: 0.4, curve: Curves.easeOutCubic),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
