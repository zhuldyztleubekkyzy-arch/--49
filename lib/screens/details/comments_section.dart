import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../../app.dart';
import '../../l10n/strings.dart';
import '../../services/store_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';

class CommentsSection extends StatefulWidget {
  const CommentsSection({super.key, required this.tvId});
  final int tvId;

  @override
  State<CommentsSection> createState() => _CommentsSectionState();
}

class _CommentsSectionState extends State<CommentsSection> {
  late final Stream<List<Comment>> _comments = StoreService.instance.comments(widget.tvId);

  Future<void> _write() async {
    final s = S.of(context);
    final user = CurrentUser.of(context);
    final controller = TextEditingController();
    var rating = 8;

    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(20, 0, 20, MediaQuery.viewInsetsOf(ctx).bottom + 20),
        child: StatefulBuilder(
          builder: (ctx, setSheet) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(s.yourRating, style: const TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  children: [
                    for (var i = 1; i <= 10; i++)
                      GestureDetector(
                        onTap: () => setSheet(() => rating = i),
                        child: Padding(
                          padding: const EdgeInsets.all(2),
                          child: Icon(
                            i <= rating ? Icons.star_rounded : Icons.star_outline_rounded,
                            color: AppColors.gold,
                            size: 30,
                          ),
                        ),
                      ),
                    const SizedBox(width: 8),
                    Text('$rating/10', style: const TextStyle(fontWeight: FontWeight.w800)),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: controller,
                autofocus: true,
                minLines: 3,
                maxLines: 6,
                maxLength: 1000,
                decoration: InputDecoration(hintText: s.writeComment),
              ),
              const SizedBox(height: 8),
              FilledButton(
                onPressed: () {
                  if (controller.text.trim().isEmpty) return;
                  Navigator.pop(ctx, true);
                },
                child: Text(s.send),
              ),
            ],
          ),
        ),
      ),
    );

    final text = controller.text;
    controller.dispose();
    if (ok != true) return;
    try {
      await StoreService.instance.addComment(widget.tvId, user, text, rating);
    } catch (e) {
      if (mounted) showSnack(context, s.errGeneric);
    }
  }

  Future<void> _delete(Comment c) async {
    final s = S.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.deleteCommentQ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(s.no)),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(s.yes)),
        ],
      ),
    );
    if (ok == true) {
      try {
        await StoreService.instance.deleteComment(widget.tvId, c.id);
      } catch (_) {
        if (mounted) showSnack(context, s.errGeneric);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final user = CurrentUser.of(context);
    final dateFormat = DateFormat.yMMMd(s.lang);

    return StreamBuilder<List<Comment>>(
      stream: _comments,
      builder: (context, snap) {
        final comments = snap.data ?? const [];
        final avg = comments.isEmpty ? 0.0 : comments.map((c) => c.rating).reduce((a, b) => a + b) / comments.length;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionHeader('${s.comments}${comments.isEmpty ? '' : ' (${comments.length})'}'),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  if (comments.isNotEmpty) ...[
                    const Icon(Icons.star_rounded, color: AppColors.gold),
                    const SizedBox(width: 4),
                    Text(avg.toStringAsFixed(1), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                    const Text(' / 10', style: TextStyle(color: AppColors.textMuted)),
                  ],
                  const Spacer(),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(minimumSize: const Size(0, 40)),
                    onPressed: _write,
                    icon: const Icon(Icons.rate_review_outlined, size: 18),
                    label: Text(s.writeComment.replaceAll('...', '')),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            if (comments.isEmpty)
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(s.noComments, style: const TextStyle(color: AppColors.textMuted)),
              ),
            for (final c in comments)
              Container(
                margin: const EdgeInsets.fromLTRB(16, 6, 16, 6),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(14)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        InitialAvatar(c.userName, radius: 16),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(c.userName, style: const TextStyle(fontWeight: FontWeight.w700)),
                              if (c.createdAt != null)
                                Text(
                                  dateFormat.format(c.createdAt!),
                                  style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                                ),
                            ],
                          ),
                        ),
                        if (c.rating > 0) ...[
                          const Icon(Icons.star_rounded, size: 16, color: AppColors.gold),
                          Text(' ${c.rating}', style: const TextStyle(fontWeight: FontWeight.w700)),
                        ],
                        if (c.uid == user.uid || user.isAdmin)
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            icon: const Icon(Icons.delete_outline, size: 20, color: AppColors.textMuted),
                            onPressed: () => _delete(c),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(c.text, style: const TextStyle(height: 1.4)),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}
