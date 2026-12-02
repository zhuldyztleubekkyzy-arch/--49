import 'dart:js_interop';
import 'dart:ui_web' as ui_web;

import 'package:flutter/widgets.dart';
import 'package:web/web.dart' as web;

/// `src` сілтемесін толық экранға рұқсаты бар iframe ретінде көрсетеді.
class WebFrame extends StatefulWidget {
  const WebFrame({super.key, required this.src, this.onLoaded});
  final Uri src;
  final VoidCallback? onLoaded;

  @override
  State<WebFrame> createState() => _WebFrameState();
}

class _WebFrameState extends State<WebFrame> {
  static int _counter = 0;
  late final String _viewType = 'dorama-web-frame-${_counter++}';
  late final web.HTMLIFrameElement _frame;

  @override
  void initState() {
    super.initState();
    _frame = web.HTMLIFrameElement()
      ..style.border = '0'
      ..style.width = '100%'
      ..style.height = '100%'
      ..style.backgroundColor = '#000'
      ..allow = 'autoplay; encrypted-media; fullscreen; picture-in-picture'
      ..allowFullscreen = true
      ..referrerPolicy = 'strict-origin-when-cross-origin'
      ..src = widget.src.toString();
    _frame.addEventListener('load', ((web.Event _) => widget.onLoaded?.call()).toJS);
    ui_web.platformViewRegistry.registerViewFactory(_viewType, (int _) => _frame);
  }

  @override
  void didUpdateWidget(WebFrame old) {
    super.didUpdateWidget(old);
    if (old.src != widget.src) _frame.src = widget.src.toString();
  }

  @override
  Widget build(BuildContext context) => HtmlElementView(viewType: _viewType);
}
