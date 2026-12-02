import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';
import 'package:webview_flutter_wkwebview/webview_flutter_wkwebview.dart';

import '../../l10n/strings.dart';
import '../../models/models.dart';
import '../../services/store_service.dart';
import '../../services/vk_link.dart';
import '../../theme/app_theme.dart';
import '../../widgets/web_frame/web_frame.dart';

class PlayItem {
  const PlayItem(this.season, this.episode, this.url);
  final int season;
  final int episode;
  final String url;
}

/// Android/iOS-та ортақ WebView контроллері: инлайн ойнату + толық экран.
WebViewController createVideoController({
  required BuildContext context,
  void Function(bool loading)? onLoading,
  VoidCallback? onError,
}) {
  late final PlatformWebViewControllerCreationParams params;
  if (WebViewPlatform.instance is WebKitWebViewPlatform) {
    params = WebKitWebViewControllerCreationParams(
      allowsInlineMediaPlayback: true,
      mediaTypesRequiringUserAction: const <PlaybackMediaTypes>{},
    );
  } else {
    params = const PlatformWebViewControllerCreationParams();
  }

  final controller = WebViewController.fromPlatformCreationParams(params)
    ..setJavaScriptMode(JavaScriptMode.unrestricted)
    ..setBackgroundColor(Colors.black)
    ..setNavigationDelegate(
      NavigationDelegate(
        onPageStarted: (_) => onLoading?.call(true),
        onPageFinished: (_) => onLoading?.call(false),
        onWebResourceError: (e) {
          if (e.isForMainFrame ?? true) onError?.call();
        },
      ),
    );

  final platform = controller.platform;
  if (platform is AndroidWebViewController) {
    platform.setMediaPlaybackRequiresUserGesture(false);
    // Плеердегі «толық экран» батырмасы үшін
    platform.setCustomWidgetCallbacks(
      onShowCustomWidget: (widget, onHidden) {
        Navigator.of(context).push(_FullscreenVideoRoute(widget, onHidden));
      },
      onHideCustomWidget: () {
        final nav = Navigator.of(context);
        if (nav.canPop()) nav.pop();
      },
    );
  }
  return controller;
}

class _FullscreenVideoRoute extends PageRoute<void> {
  _FullscreenVideoRoute(this.child, this.onHidden);
  final Widget child;
  final VoidCallback onHidden;

  @override
  Color get barrierColor => Colors.black;
  @override
  String? get barrierLabel => null;
  @override
  bool get maintainState => true;
  @override
  Duration get transitionDuration => Duration.zero;

  @override
  Widget buildPage(BuildContext context, Animation<double> a, Animation<double> b) {
    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) onHidden();
      },
      child: ColoredBox(color: Colors.black, child: child),
    );
  }
}

/// VK Видео ойнатқышы (vkvideo.ru embed), келесі/алдыңғы серия батырмаларымен.
class PlayerScreen extends StatefulWidget {
  const PlayerScreen({super.key, required this.drama, required this.playlist, required this.startIndex});

  final Drama drama;
  final List<PlayItem> playlist;
  final int startIndex;

  @override
  State<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends State<PlayerScreen> {
  WebViewController? _controller;
  late int _index = widget.startIndex;
  bool _loading = true;
  bool _error = false;
  Uri? _webSrc; // тек вебте (PWA)
  bool _started = false;

  PlayItem get _item => widget.playlist[_index];

  @override
  void initState() {
    super.initState();
    SystemChrome.setPreferredOrientations(DeviceOrientation.values);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      if (!kIsWeb) {
        _controller = createVideoController(
        context: context,
        onLoading: (v) {
          if (mounted) setState(() => _loading = v);
        },
        onError: () {
          if (mounted) setState(() => _error = true);
        },
      );
      }
      _open(_index);
    }
  }

  @override
  void dispose() {
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  void _open(int index) {
    setState(() {
      _index = index;
      _error = false;
      _loading = true;
    });
    final ref = VkVideoRef.parse(_item.url);
    if (ref == null) {
      setState(() {
        _error = true;
        _loading = false;
      });
      return;
    }
    if (kIsWeb) {
      setState(() => _webSrc = ref.embedUri);
    } else {
      _controller!.loadRequest(ref.embedUri);
    }
    StoreService.instance.saveHistory(widget.drama, _item.season, _item.episode).catchError((_) {});
  }

  void _openExternally() {
    final ref = VkVideoRef.parse(_item.url);
    final uri = ref?.pageUri ?? Uri.tryParse(_item.url);
    if (uri != null) launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final landscape = MediaQuery.orientationOf(context) == Orientation.landscape;
    SystemChrome.setEnabledSystemUIMode(landscape ? SystemUiMode.immersiveSticky : SystemUiMode.edgeToEdge);

    final video = Stack(
      children: [
        if (_controller != null) WebViewWidget(controller: _controller!),
        if (_webSrc != null && !_error)
          WebFrame(
            src: _webSrc!,
            onLoaded: () {
              if (mounted) setState(() => _loading = false);
            },
          ),
        if (_loading && !_error) const Center(child: CircularProgressIndicator(color: AppColors.primary)),
        if (_error)
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.error_outline, color: Colors.white70, size: 40),
                const SizedBox(height: 8),
                Text(s.playerError, style: const TextStyle(color: Colors.white)),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  children: [
                    OutlinedButton(onPressed: () => _open(_index), child: Text(s.retry)),
                    FilledButton(onPressed: _openExternally, child: Text(s.openInBrowser)),
                  ],
                ),
              ],
            ),
          ),
      ],
    );

    if (landscape) {
      return Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          children: [
            Positioned.fill(child: video),
            Positioned(
              top: 8,
              left: 8,
              child: SafeArea(
                child: CircleAvatar(
                  backgroundColor: Colors.black54,
                  child: BackButton(color: Colors.white, onPressed: () => Navigator.of(context).maybePop()),
                ),
              ),
            ),
          ],
        ),
      );
    }

    final hasPrev = _index > 0;
    final hasNext = _index < widget.playlist.length - 1;
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.drama.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 16)),
            Text(
              '${s.season(_item.season)} · ${s.episode(_item.episode)}',
              style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
            ),
          ],
        ),
        actions: [
          IconButton(tooltip: s.openInBrowser, icon: const Icon(Icons.open_in_new), onPressed: _openExternally),
        ],
      ),
      body: Column(
        children: [
          AspectRatio(aspectRatio: 16 / 9, child: video),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: hasPrev ? () => _open(_index - 1) : null,
                    icon: const Icon(Icons.skip_previous_rounded),
                    label: Text(
                      hasPrev
                          ? s.episodeShort(widget.playlist[_index - 1].season, widget.playlist[_index - 1].episode)
                          : '—',
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: hasNext ? () => _open(_index + 1) : null,
                    icon: const Icon(Icons.skip_next_rounded),
                    label: Text(
                      hasNext
                          ? s.episodeShort(widget.playlist[_index + 1].season, widget.playlist[_index + 1].episode)
                          : '—',
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              itemCount: widget.playlist.length,
              itemBuilder: (_, i) {
                final p = widget.playlist[i];
                final current = i == _index;
                return ListTile(
                  dense: true,
                  selected: current,
                  selectedColor: AppColors.primary,
                  leading: Icon(current ? Icons.equalizer_rounded : Icons.play_arrow_rounded),
                  title: Text('${s.season(p.season)} · ${s.episode(p.episode)}'),
                  onTap: current ? null : () => _open(i),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
