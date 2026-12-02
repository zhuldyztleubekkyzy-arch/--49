import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:shimmer/shimmer.dart';

import '../l10n/strings.dart';
import '../models/models.dart';
import '../screens/details/drama_details_screen.dart';
import '../services/translate_service.dart';
import '../theme/app_theme.dart';

void openDrama(BuildContext context, Drama drama) {
  Navigator.of(context).push(MaterialPageRoute(builder: (_) => DramaDetailsScreen(drama: drama)));
}

void showSnack(BuildContext context, String text) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));
}

/// Желіден сурет: жүктелгенше — жылтыр плейсхолдер, қате болса — белгіше.
/// Ленивые тізімдердегі (серия, постер) «пайда болу» анимациясы — тек бірінші рет.
/// Тізімді айналдырып қайта көрсеткенде элемент анимациясыз, бірден көрінеді
/// (әйтпесе қайта іске қосылған анимация элементті көрінбейтін күйде қалдыратын).
/// Мәтін қосымша тілінде болмаса — автоматты аударып көрсетеді (аударылғанша түпнұсқа тұрады).
class TranslatedText extends StatefulWidget {
  const TranslatedText(this.text, {super.key, this.maxLines, this.overflow, this.style});
  final String text;
  final int? maxLines;
  final TextOverflow? overflow;
  final TextStyle? style;

  @override
  State<TranslatedText> createState() => _TranslatedTextState();
}

class _TranslatedTextState extends State<TranslatedText> {
  Future<String>? _future;
  String? _key;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _update();
  }

  @override
  void didUpdateWidget(TranslatedText old) {
    super.didUpdateWidget(old);
    _update();
  }

  void _update() {
    final lang = S.of(context).lang;
    final key = '$lang|${widget.text}';
    if (key == _key) return;
    _key = key;
    _future = TranslateService.instance.toLanguage(widget.text, lang);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String>(
      future: _future,
      builder: (context, snap) =>
          Text(snap.data ?? widget.text, maxLines: widget.maxLines, overflow: widget.overflow, style: widget.style),
    );
  }
}

final Expando<Set<int>> _shownItems = Expando<Set<int>>('shownItems');

Widget animateOnce(Object owner, int index, Widget child, Widget Function(Widget child) animate) {
  final shown = _shownItems[owner] ??= <int>{};
  if (!shown.add(index)) return child;
  return animate(child);
}

class NetImage extends StatelessWidget {
  const NetImage(this.url, {super.key, this.fit = BoxFit.cover, this.icon = Icons.movie_outlined});

  final String? url;
  final BoxFit fit;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final fallback = Container(
      color: AppColors.surfaceHigh,
      alignment: Alignment.center,
      child: Icon(icon, color: AppColors.textMuted, size: 32),
    );
    if (url == null) return fallback;
    return CachedNetworkImage(
      imageUrl: url!,
      fit: fit,
      fadeInDuration: const Duration(milliseconds: 200),
      placeholder: (_, _) => const ShimmerBox(),
      errorWidget: (_, _, _) => fallback,
    );
  }
}

class ShimmerBox extends StatelessWidget {
  const ShimmerBox({super.key, this.width, this.height, this.radius = 0});
  final double? width;
  final double? height;
  final double radius;

  @override
  Widget build(BuildContext context) => Shimmer.fromColors(
    baseColor: AppColors.surface,
    highlightColor: AppColors.surfaceHigh,
    child: Container(
      width: width,
      height: height,
      decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(radius)),
    ),
  );
}

class RatingBadge extends StatelessWidget {
  const RatingBadge(this.rating, {super.key, this.small = false});
  final double rating;
  final bool small;

  @override
  Widget build(BuildContext context) {
    if (rating <= 0) return const SizedBox.shrink();
    return Container(
      padding: EdgeInsets.symmetric(horizontal: small ? 6 : 8, vertical: small ? 2 : 4),
      decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.65), borderRadius: BorderRadius.circular(8)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.star_rounded, color: AppColors.gold, size: small ? 13 : 16),
          const SizedBox(width: 2),
          Text(
            rating.toStringAsFixed(1),
            style: TextStyle(fontSize: small ? 11 : 13, fontWeight: FontWeight.w700, color: Colors.white),
          ),
        ],
      ),
    );
  }
}

/// Дорама постері + атауы.
class PosterCard extends StatelessWidget {
  const PosterCard({super.key, required this.drama, this.width = 120, this.subtitle, this.badge});

  final Drama drama;
  final double width;
  final String? subtitle;
  final Widget? badge;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: PressableScale(
        onTap: () => openDrama(context, drama),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: 2 / 3,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    NetImage(drama.poster),
                    Positioned(top: 6, left: 6, child: RatingBadge(drama.voteAverage, small: true)),
                    if (badge != null) Positioned(bottom: 6, right: 6, child: badge!),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              drama.name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, height: 1.2),
            ),
            if (subtitle != null || drama.year != null)
              Text(
                subtitle ?? drama.year!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
              ),
          ],
        ),
      ),
    );
  }
}

class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.onSeeAll, this.padding = const EdgeInsets.fromLTRB(16, 22, 8, 10)});
  final String title;
  final VoidCallback? onSeeAll;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Row(
        children: [
          Container(
            width: 4,
            height: 18,
            decoration: BoxDecoration(gradient: AppColors.brandGradient, borderRadius: BorderRadius.circular(2)),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          ),
          if (onSeeAll != null)
            TextButton(
              onPressed: onSeeAll,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(S.of(context).seeAll, style: const TextStyle(color: AppColors.textMuted)),
                  const Icon(Icons.chevron_right, color: AppColors.textMuted, size: 18),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Көлденең постерлер қатары.
class DramaRow extends StatelessWidget {
  const DramaRow({
    super.key,
    required this.title,
    required this.dramas,
    this.onSeeAll,
    this.subtitleBuilder,
    this.badgeBuilder,
  });

  final String title;
  final List<Drama> dramas;
  final VoidCallback? onSeeAll;
  final String? Function(Drama)? subtitleBuilder;
  final Widget? Function(Drama)? badgeBuilder;

  @override
  Widget build(BuildContext context) {
    if (dramas.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(title, onSeeAll: onSeeAll),
        SizedBox(
          height: 238,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: dramas.length,
            separatorBuilder: (_, _) => const SizedBox(width: 12),
            itemBuilder: (_, i) => animateOnce(
              dramas,
              i,
              PosterCard(
                drama: dramas[i],
                subtitle: subtitleBuilder?.call(dramas[i]),
                badge: badgeBuilder?.call(dramas[i]),
              ),
              (w) => w
                  .animate(delay: (40 * (i < 8 ? i : 8)).ms)
                  .fadeIn(duration: 350.ms)
                  .slideX(begin: 0.25, duration: 450.ms, curve: Curves.easeOutCubic),
            ),
          ),
        ),
      ],
    );
  }
}

/// Future арқылы жүктелетін қатар (жүктеу кезінде — плейсхолдерлер).
class FutureDramaRow extends StatefulWidget {
  const FutureDramaRow({super.key, required this.title, required this.load, this.onSeeAll});
  final String title;
  final Future<List<Drama>> Function() load;
  final VoidCallback? onSeeAll;

  @override
  State<FutureDramaRow> createState() => _FutureDramaRowState();
}

class _FutureDramaRowState extends State<FutureDramaRow> {
  late Future<List<Drama>> _future = widget.load();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Drama>>(
      future: _future,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) return RowPlaceholder(title: widget.title);
        if (snap.hasError) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionHeader(widget.title),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: TextButton.icon(
                  onPressed: () => setState(() => _future = widget.load()),
                  icon: const Icon(Icons.refresh),
                  label: Text(S.of(context).retry),
                ),
              ),
            ],
          );
        }
        return DramaRow(title: widget.title, dramas: snap.data ?? const [], onSeeAll: widget.onSeeAll);
      },
    );
  }
}

class RowPlaceholder extends StatelessWidget {
  const RowPlaceholder({super.key, required this.title});
  final String title;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      SectionHeader(title),
      SizedBox(
        height: 238,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          itemCount: 5,
          separatorBuilder: (_, _) => const SizedBox(width: 12),
          itemBuilder: (_, _) => const ShimmerBox(width: 120, height: 180, radius: 12),
        ),
      ),
    ],
  );
}

/// Постерлер торы (іздеу, таңдаулы, каталог).
class DramaGrid extends StatelessWidget {
  const DramaGrid({super.key, required this.dramas, this.controller, this.footer, this.padding});
  final List<Drama> dramas;
  final ScrollController? controller;
  final Widget? footer;
  final EdgeInsets? padding;

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      controller: controller,
      slivers: [
        SliverPadding(
          padding: padding ?? const EdgeInsets.fromLTRB(16, 8, 16, 16),
          sliver: SliverGrid(
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 150,
              mainAxisSpacing: 16,
              crossAxisSpacing: 12,
              childAspectRatio: 0.52,
            ),
            delegate: SliverChildBuilderDelegate(
              (_, i) => animateOnce(
                dramas,
                i,
                PosterCard(drama: dramas[i], width: double.infinity),
                (w) => w
                    .animate(delay: ((i % 12) * 35).ms)
                    .fadeIn(duration: 300.ms)
                    .scaleXY(begin: 0.92, duration: 350.ms, curve: Curves.easeOutBack),
              ),
              childCount: dramas.length,
            ),
          ),
        ),
        if (footer != null) SliverToBoxAdapter(child: footer),
      ],
    );
  }
}

class MessageView extends StatelessWidget {
  const MessageView({super.key, required this.icon, required this.title, this.subtitle, this.action});
  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(color: AppColors.surfaceHigh, shape: BoxShape.circle),
              child: Icon(icon, size: 40, color: AppColors.textMuted),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            ),
            if (subtitle != null) ...[
              const SizedBox(height: 6),
              Text(
                subtitle!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.textMuted),
              ),
            ],
            if (action != null) ...[const SizedBox(height: 16), action!],
          ].animate(interval: 80.ms).fadeIn(duration: 350.ms).slideY(begin: 0.15),
        ),
      ),
    );
  }
}

class ErrorRetry extends StatelessWidget {
  const ErrorRetry({super.key, required this.onRetry, this.message});
  final VoidCallback onRetry;
  final String? message;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return MessageView(
      icon: Icons.wifi_off_rounded,
      title: message ?? s.errorLoad,
      action: FilledButton.icon(onPressed: onRetry, icon: const Icon(Icons.refresh), label: Text(s.retry)),
    );
  }
}

/// Пайдаланушы аты бойынша дөңгелек аватар (бос атқа құламайды).
class InitialAvatar extends StatelessWidget {
  const InitialAvatar(this.name, {super.key, this.radius = 20});
  final String name;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final letter = name.trim().isEmpty ? '?' : name.trim().characters.first.toUpperCase();
    return Container(
      width: radius * 2,
      height: radius * 2,
      alignment: Alignment.center,
      decoration: const BoxDecoration(gradient: AppColors.brandGradient, shape: BoxShape.circle),
      child: Text(
        letter,
        style: TextStyle(fontSize: radius * 0.85, fontWeight: FontWeight.w800, color: Colors.white),
      ),
    );
  }
}

/// Басқанда сәл кішірейетін (серіппелі) орауыш — батырмалар мен карточкаларға.
class PressableScale extends StatefulWidget {
  const PressableScale({super.key, required this.child, this.onTap, this.scale = 0.96});
  final Widget child;
  final VoidCallback? onTap;
  final double scale;

  @override
  State<PressableScale> createState() => _PressableScaleState();
}

class _PressableScaleState extends State<PressableScale> {
  bool _down = false;

  void _set(bool v) {
    if (widget.onTap == null) return;
    if (_down != v) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => _set(true),
      onTapUp: (_) => _set(false),
      onTapCancel: () => _set(false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _down ? widget.scale : 1,
        duration: const Duration(milliseconds: 140),
        curve: Curves.easeOut,
        child: AnimatedOpacity(
          opacity: widget.onTap == null ? 0.7 : 1,
          duration: const Duration(milliseconds: 200),
          child: widget.child,
        ),
      ),
    );
  }
}
