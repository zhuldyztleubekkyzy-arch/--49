import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../l10n/strings.dart';
import '../../models/models.dart';
import '../../theme/app_theme.dart';
import '../../widgets/web_frame/web_frame.dart';
import 'player_screen.dart';

/// TMDB-ден келген YouTube трейлерін қосымша ішінде ойнату.
class TrailerScreen extends StatefulWidget {
  const TrailerScreen({super.key, required this.video, required this.title});
  final Video video;
  final String title;

  @override
  State<TrailerScreen> createState() => _TrailerScreenState();
}

class _TrailerScreenState extends State<TrailerScreen> {
  WebViewController? _controller;
  bool _loading = true;

  Uri get _embedUri => Uri.parse(
    'https://www.youtube.com/embed/${Uri.encodeComponent(widget.video.key)}?autoplay=1&playsinline=1&rel=0&modestbranding=1',
  );

  Uri get _youtubeUri => Uri.parse('https://www.youtube.com/watch?v=${widget.video.key}');

  @override
  void initState() {
    super.initState();
    SystemChrome.setPreferredOrientations(DeviceOrientation.values);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_controller != null || kIsWeb) return;
    _controller = createVideoController(
      context: context,
      onLoading: (v) {
        if (mounted) setState(() => _loading = v);
      },
    );
    // YouTube embed-ке referer керек, сондықтан iframe-ді HTML арқылы жүктейміз.
    final key = Uri.encodeComponent(widget.video.key);
    _controller!.loadHtmlString('''
<!DOCTYPE html>
<html><head>
<meta name="viewport" content="width=device-width, initial-scale=1, maximum-scale=1">
<style>html,body{margin:0;padding:0;background:#000;height:100%;overflow:hidden}
iframe{position:absolute;top:0;left:0;width:100%;height:100%;border:0}</style>
</head><body>
<iframe src="https://www.youtube.com/embed/$key?autoplay=1&playsinline=1&rel=0&modestbranding=1"
 allow="autoplay; encrypted-media; picture-in-picture; fullscreen" allowfullscreen
 referrerpolicy="strict-origin-when-cross-origin"></iframe>
</body></html>''', baseUrl: 'https://www.youtube.com');
  }

  @override
  void dispose() {
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final landscape = MediaQuery.orientationOf(context) == Orientation.landscape;
    final player = Stack(
      children: [
        if (_controller != null) WebViewWidget(controller: _controller!),
        if (kIsWeb)
          WebFrame(
            src: _embedUri,
            onLoaded: () {
              if (mounted) setState(() => _loading = false);
            },
          ),
        if (_loading) const Center(child: CircularProgressIndicator(color: AppColors.primary)),
      ],
    );

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: landscape
          ? null
          : AppBar(
              backgroundColor: Colors.black,
              title: Text('${s.trailer} · ${widget.title}', maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
      body: landscape
          ? SafeArea(child: player)
          : Column(
              children: [
                AspectRatio(aspectRatio: 16 / 9, child: player),
                const SizedBox(height: 16),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text(widget.video.name, style: const TextStyle(color: AppColors.textMuted)),
                ),
                const SizedBox(height: 12),
                TextButton.icon(
                  onPressed: () => launchUrl(_youtubeUri, mode: LaunchMode.externalApplication),
                  icon: const Icon(Icons.open_in_new),
                  label: Text(s.openInYoutube),
                ),
              ],
            ),
    );
  }
}
