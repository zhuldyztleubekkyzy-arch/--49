import 'dart:convert';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

import '../../config/app_config.dart';
import '../../l10n/strings.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';

class _Msg {
  _Msg(this.text, this.isUser, {this.image});
  final String text;
  final bool isUser;
  final Uint8List? image;
}

/// DoramaAI — Gemini негізіндегі дорама көмекшісі (таңдалған тілде жауап береді).
class AiChatScreen extends StatefulWidget {
  const AiChatScreen({super.key});

  @override
  State<AiChatScreen> createState() => _AiChatScreenState();
}

class _AiChatScreenState extends State<AiChatScreen> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  final _picker = ImagePicker();
  final List<_Msg> _messages = [];
  final List<Map<String, dynamic>> _history = []; // Gemini-ге жіберілетін диалог
  Uint8List? _image;
  String _imageMime = 'image/jpeg';
  bool _loading = false;

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    try {
      final x = await _picker.pickImage(source: ImageSource.gallery, maxWidth: 1024, maxHeight: 1024, imageQuality: 85);
      if (x == null) return;
      final bytes = await x.readAsBytes();
      final lower = x.name.toLowerCase();
      final mime =
          x.mimeType ??
          (lower.endsWith('.png') ? 'image/png' : (lower.endsWith('.webp') ? 'image/webp' : 'image/jpeg'));
      if (mounted) {
        setState(() {
          _image = bytes;
          _imageMime = mime;
        });
      }
    } catch (_) {
      if (mounted) showSnack(context, S.of(context).errGeneric);
    }
  }

  void _scrollDown() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _send() async {
    final s = S.of(context);
    final text = _input.text.trim();
    final image = _image;
    final mime = _imageMime;
    if ((text.isEmpty && image == null) || _loading) return;

    setState(() {
      _messages.add(_Msg(text.isEmpty ? s.photoSent : text, true, image: image));
      _image = null;
      _loading = true;
    });
    _input.clear();
    _scrollDown();

    final parts = <Map<String, dynamic>>[];
    if (image != null) {
      parts.add({
        'inline_data': {'mime_type': mime, 'data': base64Encode(image)},
      });
    }
    parts.add({'text': text.isEmpty ? s.aiImagePrompt : text});
    _history.add({'role': 'user', 'parts': parts});

    final reply = await _ask(s);
    if (!mounted) return;
    setState(() {
      _messages.add(_Msg(reply, false));
      _loading = false;
    });
    _scrollDown();
  }

  Future<String> _ask(S s) async {
    try {
      final body = jsonEncode({
        'systemInstruction': {
          'parts': [
            {
              'text':
                  'You are DoramaAI, a friendly expert on Asian TV dramas (Korean, Chinese, Japanese, '
                  'Thai, Taiwanese) inside the Dorama Alem app. Recommend dramas, explain plots without '
                  'major spoilers, talk about actors, recognise well-known actors from photos. '
                  'Keep answers short (3-5 short paragraphs), use a few emojis. If the user asks about '
                  'something unrelated to dramas, politely steer back to dramas. ${s.aiSystemLanguage}',
            },
          ],
        },
        'contents': _history,
        'generationConfig': {'temperature': 0.7, 'maxOutputTokens': 1024},
      });

      // Модель бос болмаса (429/500/503) немесе қолжетімсіз болса (404) — келесі модельге көшеміз.
      late http.Response res;
      // Модель уақытша бос болмаса (429/500/503) — үзіліспен тағы бірнеше рет сұраймыз.
      final uri = Uri.https(
        'generativelanguage.googleapis.com',
        '/v1beta/models/${AppConfig.geminiModel}:generateContent',
      );
      const busy = [429, 500, 503];
      const delays = [Duration(seconds: 2), Duration(seconds: 4), Duration(seconds: 8)];
      for (var attempt = 0; ; attempt++) {
        res = await http
            .post(uri, headers: {'Content-Type': 'application/json', 'x-goog-api-key': AppConfig.geminiKey}, body: body)
            .timeout(const Duration(seconds: 60));
        if (!busy.contains(res.statusCode) || attempt >= delays.length) break;
        await Future<void>.delayed(delays[attempt]);
      }

      final data = res.body.isEmpty ? null : jsonDecode(utf8.decode(res.bodyBytes));
      if (res.statusCode != 200) {
        _history.removeLast();
        if (busy.contains(res.statusCode)) return '⏳ ${s.aiBusy}';
        final err = data is Map ? data['error'] : null;
        final msg = err is Map ? err['message'] : null;
        return '⚠️ ${s.errGeneric}${msg != null ? '\n$msg' : ''}';
      }
      final candidates = data['candidates'];
      final content = (candidates is List && candidates.isNotEmpty) ? candidates[0]['content'] : null;
      final partsOut = content is Map ? content['parts'] : null;
      final answer = (partsOut is List) ? partsOut.map((p) => p['text'] ?? '').join().trim() : '';
      if (answer.isEmpty) {
        _history.removeLast();
        return s.errGeneric;
      }
      _history.add({
        'role': 'model',
        'parts': [
          {'text': answer},
        ],
      });
      // Диалог тым ұзарып кетпесін
      while (_history.length > 20) {
        _history.removeAt(0);
      }
      return answer;
    } catch (_) {
      if (_history.isNotEmpty && _history.last['role'] == 'user') {
        _history.removeLast();
      }
      return '⚠️ ${s.errNetwork}';
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final enabled = AppConfig.hasGeminiKey;
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            const Icon(Icons.auto_awesome, color: AppColors.primary),
            const SizedBox(width: 8),
            Text(s.aiAssistant),
          ],
        ),
        actions: [
          IconButton(
            tooltip: s.clearChat,
            icon: const Icon(Icons.delete_sweep_outlined),
            onPressed: () => setState(() {
              _messages.clear();
              _history.clear();
            }),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              controller: _scroll,
              padding: const EdgeInsets.all(16),
              children: [
                _bubble(_Msg(enabled ? s.aiWelcome : s.aiDisabled, false)),
                for (final m in _messages) _bubble(m),
                if (_loading)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Row(
                      children: [
                        const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
                        const SizedBox(width: 10),
                        Text(s.aiThinking, style: const TextStyle(color: AppColors.textMuted)),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          if (_image != null)
            Container(
              padding: const EdgeInsets.all(8),
              color: AppColors.surface,
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.memory(_image!, width: 64, height: 64, fit: BoxFit.cover),
                  ),
                  const Spacer(),
                  IconButton(icon: const Icon(Icons.close), onPressed: () => setState(() => _image = null)),
                ],
              ),
            ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 6, 8, 8),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.add_photo_alternate_outlined),
                    onPressed: enabled ? _pickImage : null,
                  ),
                  Expanded(
                    child: TextField(
                      controller: _input,
                      enabled: enabled,
                      minLines: 1,
                      maxLines: 4,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _send(),
                      decoration: InputDecoration(
                        hintText: s.aiHint,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide.none,
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  IconButton.filled(
                    style: IconButton.styleFrom(backgroundColor: AppColors.primary),
                    onPressed: enabled && !_loading ? _send : null,
                    icon: const Icon(Icons.send_rounded, color: Colors.white),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _bubble(_Msg m) {
    return Align(
      alignment: m.isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(12),
        constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.8),
        decoration: BoxDecoration(
          gradient: m.isUser ? AppColors.brandGradient : null,
          color: m.isUser ? null : AppColors.surfaceHigh,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft: Radius.circular(m.isUser ? 18 : 4),
            bottomRight: Radius.circular(m.isUser ? 4 : 18),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (m.image != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.memory(m.image!, width: 200, fit: BoxFit.cover),
                ),
              ),
            SelectableText(m.text, style: const TextStyle(height: 1.4)),
          ],
        ),
      ),
    );
  }
}
