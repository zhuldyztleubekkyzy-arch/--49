import 'package:material_ui/material_ui.dart';

import '../../l10n/strings.dart';
import '../../models/models.dart';
import '../../services/tmdb_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';

class ActorScreen extends StatefulWidget {
  const ActorScreen({super.key, required this.personId, required this.name, this.photo});
  final int personId;
  final String name;
  final String? photo;

  @override
  State<ActorScreen> createState() => _ActorScreenState();
}

class _ActorScreenState extends State<ActorScreen> {
  Future<Person>? _future;
  String? _lang;
  bool _bioExpanded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final lang = S.of(context).tmdbLanguage;
    if (lang != _lang) {
      _lang = lang;
      _future = TmdbService.instance.person(widget.personId, language: lang);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return Scaffold(
      body: FutureBuilder<Person>(
        future: _future,
        builder: (context, snap) {
          final p = snap.data;
          return CustomScrollView(
            slivers: [
              SliverAppBar(
                expandedHeight: 360,
                pinned: true,
                backgroundColor: AppColors.background,
                title: Text(widget.name),
                flexibleSpace: FlexibleSpaceBar(
                  background: Stack(
                    fit: StackFit.expand,
                    children: [
                      NetImage(p?.photo ?? widget.photo, icon: Icons.person),
                      const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Color(0x66000000), Colors.transparent, AppColors.background],
                            stops: [0, 0.5, 1],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (snap.hasError)
                SliverFillRemaining(
                  child: ErrorRetry(
                    onRetry: () => setState(() {
                      _future = TmdbService.instance.person(widget.personId, language: _lang!);
                    }),
                  ),
                )
              else if (p == null)
                const SliverFillRemaining(child: Center(child: CircularProgressIndicator()))
              else ...[
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (p.birthday != null) _InfoRow(icon: Icons.cake_outlined, text: '${s.born}: ${p.birthday}'),
                        if (p.placeOfBirth != null) _InfoRow(icon: Icons.place_outlined, text: p.placeOfBirth!),
                        if (p.biography != null) ...[
                          const SizedBox(height: 12),
                          Text(s.biography, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                          const SizedBox(height: 6),
                          GestureDetector(
                            onTap: () => setState(() => _bioExpanded = !_bioExpanded),
                            child: TranslatedText(
                              p.biography!,
                              maxLines: _bioExpanded ? null : 6,
                              overflow: _bioExpanded ? TextOverflow.visible : TextOverflow.ellipsis,
                              style: const TextStyle(height: 1.5, color: Color(0xFFD6D6E0)),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                SliverToBoxAdapter(child: SectionHeader('${s.filmography} (${p.credits.length})')),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
                  sliver: SliverGrid(
                    gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                      maxCrossAxisExtent: 150,
                      mainAxisSpacing: 16,
                      crossAxisSpacing: 12,
                      childAspectRatio: 0.52,
                    ),
                    delegate: SliverChildBuilderDelegate(
                      (_, i) => PosterCard(drama: p.credits[i], width: double.infinity),
                      childCount: p.credits.length,
                    ),
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(
      children: [
        Icon(icon, size: 18, color: AppColors.primary),
        const SizedBox(width: 8),
        Expanded(
          child: Text(text, style: const TextStyle(color: AppColors.textMuted)),
        ),
      ],
    ),
  );
}
