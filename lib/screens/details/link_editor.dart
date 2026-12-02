import 'package:material_ui/material_ui.dart';

import '../../l10n/strings.dart';
import '../../models/models.dart';
import '../../services/store_service.dart';
import '../../services/vk_link.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';

/// Бір серияның VK сілтемесін қосу / өзгерту / жою (редактор, әкімші).
Future<void> editEpisodeLink(BuildContext context, Drama drama, Episode ep, String? current) async {
  final s = S.of(context);
  final controller = TextEditingController(text: current ?? '');
  String? error;

  final result = await showDialog<String>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) => AlertDialog(
        title: Text('${s.vkLink} · ${s.episodeShort(ep.season, ep.number)}'),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: TextInputType.url,
          decoration: InputDecoration(hintText: s.vkLinkHint, errorText: error, prefixIcon: const Icon(Icons.link)),
        ),
        actions: [
          if (current != null)
            TextButton(
              onPressed: () => Navigator.pop(ctx, ''),
              child: Text(s.delete, style: const TextStyle(color: AppColors.primary)),
            ),
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(s.cancel)),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(0, 40)),
            onPressed: () {
              final text = controller.text.trim();
              if (VkVideoRef.parse(text) == null) {
                setState(() => error = s.errVkLink);
                return;
              }
              Navigator.pop(ctx, text);
            },
            child: Text(s.save),
          ),
        ],
      ),
    ),
  );
  controller.dispose();
  if (result == null || !context.mounted) return;

  try {
    if (result.isEmpty) {
      await StoreService.instance.deleteLink(drama, ep.key);
      if (context.mounted) showSnack(context, s.linkDeleted);
    } else {
      await StoreService.instance.saveLinks(drama, {ep.key: result});
      if (context.mounted) showSnack(context, s.linkSaved);
    }
  } catch (e) {
    if (context.mounted) showSnack(context, '${s.errGeneric} ($e)');
  }
}

/// Маусымның барлық серияларына бірден сілтеме қою: әр жол — бір серия.
Future<void> bulkEditLinks(BuildContext context, Drama drama, int season) async {
  final s = S.of(context);
  final controller = TextEditingController();
  String? error;

  final lines = await showDialog<List<String>>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) => AlertDialog(
        title: Text('${s.bulkLinks} · ${s.season(season)}'),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(s.bulkHint, style: const TextStyle(color: AppColors.textMuted, fontSize: 13)),
              const SizedBox(height: 12),
              TextField(
                controller: controller,
                minLines: 6,
                maxLines: 12,
                keyboardType: TextInputType.multiline,
                style: const TextStyle(fontSize: 13),
                decoration: InputDecoration(
                  hintText: 'https://vkvideo.ru/video-1_1\nhttps://vkvideo.ru/video-1_2\n...',
                  errorText: error,
                  errorMaxLines: 3,
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(s.cancel)),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(0, 40)),
            onPressed: () {
              final all = controller.text.split('\n').map((l) => l.trim()).toList();
              while (all.isNotEmpty && all.last.isEmpty) {
                all.removeLast();
              }
              for (var i = 0; i < all.length; i++) {
                if (all[i].isNotEmpty && VkVideoRef.parse(all[i]) == null) {
                  setState(() => error = '${s.episode(i + 1)}: ${s.errVkLink}');
                  return;
                }
              }
              Navigator.pop(ctx, all);
            },
            child: Text(s.save),
          ),
        ],
      ),
    ),
  );
  controller.dispose();
  if (lines == null || !context.mounted) return;

  final links = <String, String>{
    for (var i = 0; i < lines.length; i++)
      if (lines[i].isNotEmpty) episodeKey(season, i + 1): lines[i],
  };
  if (links.isEmpty) return;
  try {
    await StoreService.instance.saveLinks(drama, links);
    if (context.mounted) showSnack(context, s.bulkSaved(links.length));
  } catch (e) {
    if (context.mounted) showSnack(context, '${s.errGeneric} ($e)');
  }
}
