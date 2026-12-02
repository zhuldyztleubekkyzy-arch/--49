import 'package:material_ui/material_ui.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app.dart';
import '../../l10n/strings.dart';
import '../../models/models.dart';
import '../../services/store_service.dart';
import '../../services/tmdb_service.dart';
import '../../services/vk_link.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import '../actor/actor_screen.dart';
import '../player/player_screen.dart';
import '../player/trailer_screen.dart';
import 'comments_section.dart';
import 'link_editor.dart';

class DramaDetailsScreen extends StatefulWidget {
  const DramaDetailsScreen({super.key, required this.drama});
  final Drama drama;

  @override
  State<DramaDetailsScreen> createState() => _DramaDetailsScreenState();
}

class _DramaDetailsScreenState extends State<DramaDetailsScreen> {
  final _tmdb = TmdbService.instance;
  final _store = StoreService.instance;

  Future<DramaDetails>? _details;
  Future<List<Episode>>? _episodes;
  late final Stream<Map<String, String>> _links = _store.episodeLinks(widget.drama.id);
  late final Stream<bool> _favorite = _store.isFavorite(widget.drama.id);
  int? _season;
  String? _lang;
  bool _overviewExpanded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final lang = S.of(context).tmdbLanguage;
    if (lang != _lang) {
      _lang = lang;
      _load(notify: false);
    }
  }

  void _load({bool notify = true}) {
    final future = _tmdb.details(widget.drama.id, language: _lang!);
    if (notify) {
      setState(() => _details = future);
    } else {
      _details = future;
    }
    future
        .then((d) {
          if (!mounted || d.seasons.isEmpty) return;
          final season = _season ?? (d.seasons.any((x) => x.number == 1) ? 1 : d.seasons.first.number);
          _selectSeason(season);
        })
        .catchError((_) {});
  }

  void _selectSeason(int season) {
    setState(() {
      _season = season;
      _episodes = _tmdb.season(widget.drama.id, season, language: _lang!);
    });
  }

  Drama _dramaFrom(DramaDetails? d) => d?.drama ?? widget.drama;

  // ------------------------- Ойнату -------------------------
  List<PlayItem> _playlist(Map<String, String> links) {
    final items = <PlayItem>[];
    final re = RegExp(r'^s(\d+)e(\d+)$');
    links.forEach((key, url) {
      final m = re.firstMatch(key);
      if (m != null) items.add(PlayItem(int.parse(m.group(1)!), int.parse(m.group(2)!), url));
    });
    items.sort((a, b) => a.season != b.season ? a.season.compareTo(b.season) : a.episode.compareTo(b.episode));
    return items;
  }

  void _openPlayer(Drama drama, List<PlayItem> list, int index) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PlayerScreen(drama: drama, playlist: list, startIndex: index),
      ),
    );
  }

  Future<void> _playEpisode(Drama drama, Episode ep, Map<String, String> links) async {
    final list = _playlist(links);
    final index = list.indexWhere((p) => p.season == ep.season && p.episode == ep.number);
    if (index >= 0) {
      _openPlayer(drama, list, index);
    } else {
      _showNoLink(drama, ep);
    }
  }

  Future<void> _playMain(Drama drama, Map<String, String> links) async {
    final list = _playlist(links);
    if (list.isEmpty) {
      _showNoLink(drama, null);
      return;
    }
    var index = 0;
    final last = await _store.lastWatched(drama.id);
    if (last != null) {
      final i = list.indexWhere((p) => p.season == last.season && p.episode == last.episode);
      if (i >= 0) index = i;
    }
    if (mounted) _openPlayer(drama, list, index);
  }

  void _showNoLink(Drama drama, Episode? ep) {
    final s = S.of(context);
    final user = CurrentUser.of(context);
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(Icons.link_off_rounded, size: 40, color: AppColors.textMuted),
              const SizedBox(height: 12),
              Text(
                s.noLink,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 20),
              OutlinedButton.icon(
                icon: const Icon(Icons.travel_explore),
                label: Text(s.searchOnVk),
                onPressed: () {
                  Navigator.pop(ctx);
                  final q = ep == null ? drama.name : '${drama.name} ${ep.number}';
                  launchUrl(vkSearchUri(q), mode: LaunchMode.externalApplication);
                },
              ),
              if (user.isEditor && ep != null) ...[
                const SizedBox(height: 10),
                FilledButton.icon(
                  icon: const Icon(Icons.add_link),
                  label: Text(s.vkLink),
                  onPressed: () {
                    Navigator.pop(ctx);
                    editEpisodeLink(context, drama, ep, null);
                  },
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  // ------------------------- Экран -------------------------
  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return Scaffold(
      body: FutureBuilder<DramaDetails>(
        future: _details,
        builder: (context, snap) {
          final details = snap.data;
          final drama = _dramaFrom(details);
          return StreamBuilder<Map<String, String>>(
            stream: _links,
            builder: (context, linkSnap) {
              final links = linkSnap.data ?? const <String, String>{};
              return CustomScrollView(
                slivers: [
                  _buildAppBar(drama),
                  SliverToBoxAdapter(
                    child: _buildHeader(
                      drama,
                      details,
                    ).animate().fadeIn(duration: 450.ms).slideY(begin: 0.15, curve: Curves.easeOutCubic),
                  ),
                  SliverToBoxAdapter(
                    child: _buildActions(
                      drama,
                      details,
                      links,
                    ).animate().fadeIn(delay: 150.ms, duration: 450.ms).slideY(begin: 0.2, curve: Curves.easeOutCubic),
                  ),
                  if (snap.hasError)
                    SliverToBoxAdapter(
                      child: SizedBox(height: 260, child: ErrorRetry(onRetry: _load)),
                    )
                  else if (details == null)
                    const SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.all(40),
                        child: Center(child: CircularProgressIndicator()),
                      ),
                    )
                  else ...[
                    SliverToBoxAdapter(child: _buildOverview(details).animate().fadeIn(duration: 400.ms)),
                    if (details.seasons.isNotEmpty) SliverToBoxAdapter(child: _buildSeasonBar(drama, details)),
                    _buildEpisodes(drama, links),
                    if (details.cast.isNotEmpty) SliverToBoxAdapter(child: _buildCast(details.cast)),
                    SliverToBoxAdapter(
                      child: DramaRow(title: s.similar, dramas: details.similar),
                    ),
                    SliverToBoxAdapter(child: CommentsSection(tvId: drama.id)),
                    const SliverToBoxAdapter(child: SizedBox(height: 40)),
                  ],
                ],
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildAppBar(Drama drama) {
    return SliverAppBar(
      expandedHeight: 230,
      pinned: true,
      stretch: true,
      backgroundColor: AppColors.background,
      leading: const Padding(
        padding: EdgeInsets.all(6),
        child: CircleAvatar(
          backgroundColor: Color(0x88000000),
          child: BackButton(color: Colors.white),
        ),
      ),
      flexibleSpace: FlexibleSpaceBar(
        background: Stack(
          fit: StackFit.expand,
          children: [
            NetImage(drama.backdrop ?? drama.posterLarge)
                .animate()
                .fadeIn(duration: 500.ms)
                .scaleXY(begin: 1.15, end: 1, duration: 1400.ms, curve: Curves.easeOutCubic),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0x66000000), Colors.transparent, AppColors.background],
                  stops: [0, 0.45, 1],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(Drama drama, DramaDetails? d) {
    final s = S.of(context);
    final meta = <String>[
      if (drama.year != null) drama.year!,
      if (drama.originCountry.isNotEmpty) s.countryName(drama.originCountry.first),
      if (d != null && d.numberOfEpisodes > 0) '${d.numberOfEpisodes} ${s.episodes.toLowerCase()}',
      if (d?.episodeRunTime != null && d!.episodeRunTime! > 0) s.minutes(d.episodeRunTime!),
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(width: 104, height: 156, child: NetImage(drama.poster)),
          ).animate().scaleXY(begin: 0.85, duration: 500.ms, curve: Curves.easeOutBack),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(drama.name, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, height: 1.15)),
                if (drama.originalName != null && drama.originalName != drama.name)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(drama.originalName!, style: const TextStyle(color: AppColors.textMuted)),
                  ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    RatingBadge(drama.voteAverage),
                    if (d?.status != null) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: (d!.isEnded ? AppColors.textMuted : AppColors.success).withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          d.isEnded ? s.ended : s.ongoing,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: d.isEnded ? AppColors.textMuted : AppColors.success,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 8),
                Text(meta.join('  •  '), style: const TextStyle(color: AppColors.textMuted, fontSize: 13)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActions(Drama drama, DramaDetails? d, Map<String, String> links) {
    final s = S.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FilledButton.icon(
            onPressed: () => _playMain(drama, links),
            icon: const Icon(Icons.play_arrow_rounded, size: 28),
            label: Text(links.isEmpty ? s.watch : '${s.watch}  ·  ${s.episodesAvailable(links.length)}'),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _ActionButton(
                  icon: Icons.smart_display_outlined,
                  label: s.trailer,
                  onTap: () {
                    final trailer = d?.trailer;
                    if (trailer == null) {
                      showSnack(context, s.noTrailer);
                    } else {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => TrailerScreen(video: trailer, title: drama.name),
                        ),
                      );
                    }
                  },
                ),
              ),
              Expanded(
                child: StreamBuilder<bool>(
                  stream: _favorite,
                  builder: (_, fav) {
                    final isFav = fav.data ?? false;
                    return _ActionButton(
                      icon: isFav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                      color: isFav ? AppColors.primary : null,
                      pop: isFav,
                      label: s.myList,
                      onTap: () async {
                        await _store.setFavorite(drama, !isFav);
                        if (mounted) showSnack(context, isFav ? s.removedFromFavorites : s.addedToFavorites);
                      },
                    );
                  },
                ),
              ),
              Expanded(
                child: _ActionButton(
                  icon: Icons.ios_share_rounded,
                  label: s.share,
                  onTap: () => Share.share('${s.shareText(drama.name)}\nhttps://www.themoviedb.org/tv/${drama.id}'),
                ),
              ),
              Expanded(
                child: _ActionButton(
                  icon: Icons.travel_explore,
                  label: 'VK',
                  onTap: () => launchUrl(vkSearchUri(drama.name), mode: LaunchMode.externalApplication),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildOverview(DramaDetails d) {
    final s = S.of(context);
    final text = d.drama.overview ?? s.noOverview;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (d.genres.isNotEmpty)
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final g in d.genres)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(color: AppColors.surfaceHigh, borderRadius: BorderRadius.circular(20)),
                    child: Text(g.name, style: const TextStyle(fontSize: 12)),
                  ),
              ],
            ),
          const SizedBox(height: 12),
          GestureDetector(
            onTap: () => setState(() => _overviewExpanded = !_overviewExpanded),
            child: AnimatedSize(
              duration: const Duration(milliseconds: 200),
              alignment: Alignment.topCenter,
              child: TranslatedText(
                text,
                maxLines: _overviewExpanded ? null : 4,
                overflow: _overviewExpanded ? TextOverflow.visible : TextOverflow.ellipsis,
                style: const TextStyle(height: 1.5, color: Color(0xFFD6D6E0)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSeasonBar(Drama drama, DramaDetails d) {
    final s = S.of(context);
    final user = CurrentUser.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(s.episodes),
        if (d.seasons.length > 1)
          SizedBox(
            height: 40,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: d.seasons.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final season = d.seasons[i];
                return ChoiceChip(
                  label: Text(season.number == 0 ? season.name : s.season(season.number)),
                  selected: season.number == _season,
                  onSelected: (_) => _selectSeason(season.number),
                );
              },
            ),
          ),
        if (user.isEditor && _season != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: OutlinedButton.icon(
              icon: const Icon(Icons.playlist_add),
              label: Text(s.bulkLinks),
              onPressed: () => bulkEditLinks(context, drama, _season!),
            ),
          ),
        const SizedBox(height: 8),
      ],
    );
  }

  Widget _buildEpisodes(Drama drama, Map<String, String> links) {
    final user = CurrentUser.of(context);
    return FutureBuilder<List<Episode>>(
      future: _episodes,
      builder: (context, snap) {
        if (_episodes == null) return const SliverToBoxAdapter(child: SizedBox.shrink());
        if (snap.connectionState != ConnectionState.done) {
          return const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            ),
          );
        }
        if (snap.hasError) {
          return SliverToBoxAdapter(
            child: Center(
              child: TextButton.icon(
                onPressed: () => _selectSeason(_season!),
                icon: const Icon(Icons.refresh),
                label: Text(S.of(context).retry),
              ),
            ),
          );
        }
        final episodes = snap.data ?? const <Episode>[];
        return SliverList.builder(
          itemCount: episodes.length,
          itemBuilder: (_, i) {
            final ep = episodes[i];
            return animateOnce(
              episodes,
              i,
              _EpisodeTile(
                episode: ep,
                hasLink: links.containsKey(ep.key),
                canEdit: user.isEditor,
                onPlay: () => _playEpisode(drama, ep, links),
                onEdit: () => editEpisodeLink(context, drama, ep, links[ep.key]),
              ),
              (w) => w
                  .animate(delay: ((i < 10 ? i : 10) * 45).ms)
                  .fadeIn(duration: 350.ms)
                  .slideX(begin: 0.08, curve: Curves.easeOutCubic),
            );
          },
        );
      },
    );
  }

  Widget _buildCast(List<CastMember> cast) {
    final s = S.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(s.cast),
        SizedBox(
          height: 150,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: cast.length,
            separatorBuilder: (_, _) => const SizedBox(width: 14),
            itemBuilder: (_, i) {
              final c = cast[i];
              return PressableScale(
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => ActorScreen(personId: c.id, name: c.name, photo: c.photo),
                  ),
                ),
                child: SizedBox(
                  width: 80,
                  child: Column(
                    children: [
                      ClipOval(
                        child: SizedBox(width: 76, height: 76, child: NetImage(c.photo, icon: Icons.person)),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        c.name,
                        maxLines: 2,
                        textAlign: TextAlign.center,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                      ),
                      if (c.character != null)
                        Text(
                          c.character!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({required this.icon, required this.label, required this.onTap, this.color, this.pop = false});
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? color;
  final bool pop;

  @override
  Widget build(BuildContext context) {
    Widget iconWidget = Icon(icon, color: color ?? AppColors.text);
    if (pop) {
      // Таңдаулыға қосқанда жүрек «секіреді»
      iconWidget = iconWidget
          .animate(key: const ValueKey('pop'))
          .scaleXY(begin: 0.4, end: 1, duration: 450.ms, curve: Curves.elasticOut);
    }
    return PressableScale(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          children: [
            iconWidget,
            const SizedBox(height: 4),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
            ),
          ],
        ),
      ),
    );
  }
}

class _EpisodeTile extends StatelessWidget {
  const _EpisodeTile({
    required this.episode,
    required this.hasLink,
    required this.canEdit,
    required this.onPlay,
    required this.onEdit,
  });

  final Episode episode;
  final bool hasLink;
  final bool canEdit;
  final VoidCallback onPlay;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final title = episode.name.isEmpty ? s.episode(episode.number) : episode.name;
    return InkWell(
      onTap: onPlay,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: SizedBox(
                width: 128,
                height: 72,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    NetImage(episode.still, icon: Icons.movie_creation_outlined),
                    Container(color: Colors.black.withValues(alpha: hasLink ? 0.15 : 0.45)),
                    Center(
                      child: Icon(
                        hasLink ? Icons.play_circle_fill_rounded : Icons.lock_clock_outlined,
                        size: hasLink ? 34 : 24,
                        color: hasLink ? Colors.white : Colors.white70,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${episode.number}. $title',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      if (episode.runtime != null && episode.runtime! > 0)
                        Text(
                          s.minutes(episode.runtime!),
                          style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                        ),
                      if (hasLink) ...[
                        if (episode.runtime != null) const SizedBox(width: 8),
                        const Icon(Icons.check_circle, size: 14, color: AppColors.success),
                        const SizedBox(width: 3),
                        const Text(
                          'VK',
                          style: TextStyle(fontSize: 12, color: AppColors.success, fontWeight: FontWeight.w700),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            if (canEdit)
              IconButton(
                tooltip: s.vkLink,
                onPressed: onEdit,
                icon: Icon(hasLink ? Icons.edit_outlined : Icons.add_link, color: AppColors.textMuted),
              ),
          ],
        ),
      ),
    );
  }
}
