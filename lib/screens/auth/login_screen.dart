import 'dart:ui';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../l10n/locale_controller.dart';
import '../../l10n/strings.dart';
import '../../services/auth_service.dart';
import '../../services/tmdb_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';

String authErrorText(S s, String code) {
  switch (code) {
    case 'invalid-email':
      return s.errEmail;
    case 'user-not-found':
    case 'wrong-password':
    case 'invalid-credential':
    case 'INVALID_LOGIN_CREDENTIALS':
      return s.errWrongCredentials;
    case 'email-already-in-use':
      return s.errEmailInUse;
    case 'account-exists-with-different-credential':
      return s.errAccountExists;
    case 'weak-password':
      return s.errWeakPassword;
    case 'network-request-failed':
      return s.errNetwork;
    case 'too-many-requests':
      return s.errTooMany;
    case 'google-failed':
      return s.errGoogle;
    default:
      return s.errGeneric;
  }
}

String? validateEmail(S s, String? v) {
  final value = v?.trim() ?? '';
  return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value) ? null : s.errEmail;
}

/// 0 — бос, 1 — әлсіз, 2 — орташа, 3 — мықты.
int passwordStrength(String p) {
  if (p.isEmpty) return 0;
  var score = 0;
  if (p.length >= 8) score++;
  if (p.length >= 12) score++;
  if (RegExp(r'[A-ZА-ЯӘҒҚҢӨҰҮҺІ]').hasMatch(p) && RegExp(r'[a-zа-яәғқңөұүһі]').hasMatch(p)) score++;
  if (RegExp(r'\d').hasMatch(p)) score++;
  if (RegExp(r'[^A-Za-z0-9А-Яа-я]').hasMatch(p)) score++;
  if (p.length < 6) return 1;
  return score <= 2 ? 1 : (score <= 3 ? 2 : 3);
}

class LanguageMenuButton extends StatelessWidget {
  const LanguageMenuButton({super.key});

  @override
  Widget build(BuildContext context) {
    final current = Localizations.localeOf(context).languageCode;
    return PopupMenuButton<String>(
      tooltip: S.of(context).language,
      onSelected: LocaleController.instance.setLanguage,
      itemBuilder: (_) => [
        for (final code in S.supportedLanguages)
          CheckedPopupMenuItem(value: code, checked: code == current, child: Text(S.languageNames[code]!)),
      ],
      child: Container(
        margin: const EdgeInsets.all(8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.language, size: 18),
            const SizedBox(width: 6),
            Text(current.toUpperCase(), style: const TextStyle(fontWeight: FontWeight.w700)),
          ],
        ),
      ),
    );
  }
}

/// Кіру / тіркелу — бір экранда, анимациялы постер қабырғасымен.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();

  bool _register = false;
  bool _obscure = true;
  bool _terms = false;
  String? _busy; // 'email' | 'google'

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _toggleMode(bool register) {
    if (register == _register) return;
    _form.currentState?.reset();
    setState(() => _register = register);
  }

  Future<void> _run(String kind, Future<String?> Function() action) async {
    if (_busy != null) return;
    FocusScope.of(context).unfocus();
    setState(() => _busy = kind);
    final error = await action();
    if (!mounted) return;
    setState(() => _busy = null);
    final s = S.of(context);
    if (error == null) {
      if (_register && kind == 'email') showSnack(context, s.registerSuccess);
      return;
    }
    if (error == 'canceled') return;
    showSnack(context, authErrorText(s, error));
  }

  void _submitEmail() {
    final s = S.of(context);
    if (!_form.currentState!.validate()) return;
    if (_register && !_terms) {
      showSnack(context, s.errTerms);
      return;
    }
    final auth = AuthService.instance;
    _run(
      'email',
      () => _register ? auth.signUp(_name.text, _email.text, _password.text) : auth.signIn(_email.text, _password.text),
    );
  }

  Future<void> _reset() async {
    final s = S.of(context);
    if (validateEmail(s, _email.text) != null) {
      showSnack(context, s.errEmail);
      return;
    }
    final error = await AuthService.instance.resetPassword(_email.text);
    if (!mounted) return;
    showSnack(context, error == null ? s.resetSent : authErrorText(s, error));
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return Scaffold(
      resizeToAvoidBottomInset: true,
      body: Stack(
        children: [
          const Positioned.fill(child: _PosterWall()),
          const Positioned.fill(child: _GlowBlobs()),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    AppColors.background.withValues(alpha: 0.55),
                    AppColors.background.withValues(alpha: 0.85),
                    AppColors.background,
                  ],
                  stops: const [0, 0.45, 0.8],
                ),
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                const Align(alignment: Alignment.centerRight, child: LanguageMenuButton()),
                Expanded(
                  child: Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 440),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const _AnimatedLogo(),
                            const SizedBox(height: 14),
                            Text(
                                  'Dorama Alem',
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w900, letterSpacing: 0.5),
                                )
                                .animate()
                                .fadeIn(delay: 150.ms, duration: 500.ms)
                                .slideY(begin: 0.3, curve: Curves.easeOutCubic),
                            const SizedBox(height: 6),
                            Text(
                              s.authTagline,
                              textAlign: TextAlign.center,
                              style: const TextStyle(color: AppColors.textMuted, height: 1.4),
                            ).animate().fadeIn(delay: 250.ms, duration: 500.ms),
                            const SizedBox(height: 26),
                            _glassCard(s)
                                .animate()
                                .fadeIn(delay: 350.ms, duration: 600.ms)
                                .slideY(begin: 0.12, curve: Curves.easeOutCubic),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _glassCard(S s) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(28),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.surface.withValues(alpha: 0.72),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
          ),
          child: Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _ModeSwitch(
                  register: _register,
                  loginLabel: s.login,
                  registerLabel: s.register,
                  onChanged: _toggleMode,
                ),
                const SizedBox(height: 18),
                AnimatedSwitcher(
                  duration: 250.ms,
                  child: Text(
                    _register ? s.createAccount : s.welcomeBack,
                    key: ValueKey(_register),
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                  ),
                ),
                const SizedBox(height: 16),
                _SocialButton(
                  label: s.continueWithGoogle,
                  loading: _busy == 'google',
                  background: Colors.white,
                  foreground: const Color(0xFF1F1F1F),
                  leading: const _GoogleMark(),
                  onTap: () => _run('google', AuthService.instance.signInWithGoogle),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    const Expanded(child: Divider()),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Text(s.orWithEmail, style: const TextStyle(color: AppColors.textMuted, fontSize: 13)),
                    ),
                    const Expanded(child: Divider()),
                  ],
                ),
                const SizedBox(height: 16),
                AnimatedSize(
                  duration: 300.ms,
                  curve: Curves.easeOutCubic,
                  alignment: Alignment.topCenter,
                  child: _register
                      ? Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: TextFormField(
                            controller: _name,
                            textCapitalization: TextCapitalization.words,
                            textInputAction: TextInputAction.next,
                            autofillHints: const [AutofillHints.name],
                            decoration: InputDecoration(
                              labelText: s.name,
                              prefixIcon: const Icon(Icons.person_outline),
                            ),
                            validator: (v) => (v == null || v.trim().isEmpty) ? s.errName : null,
                          ).animate().fadeIn(duration: 300.ms).slideX(begin: -0.05),
                        )
                      : const SizedBox(width: double.infinity),
                ),
                TextFormField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.email],
                  decoration: InputDecoration(labelText: s.email, prefixIcon: const Icon(Icons.alternate_email)),
                  validator: (v) => validateEmail(s, v),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _password,
                  obscureText: _obscure,
                  autofillHints: [_register ? AutofillHints.newPassword : AutofillHints.password],
                  textInputAction: _register ? TextInputAction.next : TextInputAction.done,
                  onChanged: (_) {
                    if (_register) setState(() {});
                  },
                  onFieldSubmitted: (_) {
                    if (!_register) _submitEmail();
                  },
                  decoration: InputDecoration(
                    labelText: s.password,
                    prefixIcon: const Icon(Icons.lock_outline),
                    suffixIcon: IconButton(
                      icon: AnimatedSwitcher(
                        duration: 200.ms,
                        child: Icon(
                          _obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                          key: ValueKey(_obscure),
                        ),
                      ),
                      onPressed: () => setState(() => _obscure = !_obscure),
                    ),
                  ),
                  validator: (v) {
                    if (v == null || v.isEmpty) return s.errPassword;
                    if (_register && v.length < 6) return s.errPasswordShort;
                    return null;
                  },
                ),
                AnimatedSize(
                  duration: 300.ms,
                  curve: Curves.easeOutCubic,
                  alignment: Alignment.topCenter,
                  child: _register ? _registerExtras(s) : _loginExtras(s),
                ),
                const SizedBox(height: 16),
                _GradientButton(
                  label: _register ? s.register : s.login,
                  loading: _busy == 'email',
                  onTap: _submitEmail,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _loginExtras(S s) => Align(
    alignment: Alignment.centerRight,
    child: TextButton(onPressed: _reset, child: Text(s.forgotPassword)),
  );

  Widget _registerExtras(S s) {
    final strength = passwordStrength(_password.text);
    final colors = [AppColors.surfaceHigh, const Color(0xFFEF4444), AppColors.gold, AppColors.success];
    final labels = ['', s.pwWeak, s.pwMedium, s.pwStrong];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 10),
        Row(
          children: [
            for (var i = 1; i <= 3; i++) ...[
              Expanded(
                child: AnimatedContainer(
                  duration: 300.ms,
                  height: 5,
                  decoration: BoxDecoration(
                    color: i <= strength ? colors[strength] : AppColors.surfaceHigh,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
              if (i < 3) const SizedBox(width: 6),
            ],
            const SizedBox(width: 10),
            SizedBox(
              width: 72,
              child: AnimatedSwitcher(
                duration: 200.ms,
                child: Text(
                  labels[strength],
                  key: ValueKey(strength),
                  textAlign: TextAlign.right,
                  style: TextStyle(fontSize: 12, color: colors[strength], fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: _confirm,
          obscureText: _obscure,
          textInputAction: TextInputAction.done,
          onFieldSubmitted: (_) => _submitEmail(),
          decoration: InputDecoration(labelText: s.confirmPassword, prefixIcon: const Icon(Icons.lock_reset)),
          validator: (v) => v != _password.text ? s.errPasswordMatch : null,
        ),
        const SizedBox(height: 6),
        InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: () => setState(() => _terms = !_terms),
          child: Row(
            children: [
              Checkbox(value: _terms, onChanged: (v) => setState(() => _terms = v ?? false)),
              Expanded(child: Text(s.acceptTerms, style: const TextStyle(fontSize: 13))),
            ],
          ),
        ),
      ],
    );
  }
}

// ======================= Анимациялы бөлшектер =======================

class _AnimatedLogo extends StatelessWidget {
  const _AnimatedLogo();

  @override
  Widget build(BuildContext context) {
    return Center(
      child:
          Container(
                width: 84,
                height: 84,
                decoration: BoxDecoration(
                  gradient: AppColors.brandGradient,
                  borderRadius: BorderRadius.circular(26),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.5),
                      blurRadius: 32,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: const Icon(Icons.live_tv_rounded, size: 46, color: Colors.white),
              )
              .animate()
              .scale(begin: const Offset(0.6, 0.6), duration: 600.ms, curve: Curves.elasticOut)
              .fadeIn(duration: 300.ms)
              .then(delay: 400.ms)
              .animate(onPlay: (c) => c.repeat(reverse: true))
              .scaleXY(end: 1.06, duration: 1800.ms, curve: Curves.easeInOut),
    );
  }
}

/// Кіру/Тіркелу ауыстырғышы — жылжымалы индикатормен.
class _ModeSwitch extends StatelessWidget {
  const _ModeSwitch({
    required this.register,
    required this.loginLabel,
    required this.registerLabel,
    required this.onChanged,
  });

  final bool register;
  final String loginLabel;
  final String registerLabel;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 48,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: AppColors.surfaceHigh, borderRadius: BorderRadius.circular(16)),
      child: Stack(
        children: [
          AnimatedAlign(
            duration: 320.ms,
            curve: Curves.easeOutBack,
            alignment: register ? Alignment.centerRight : Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: 0.5,
              heightFactor: 1,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: AppColors.brandGradient,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [BoxShadow(color: AppColors.primary.withValues(alpha: 0.35), blurRadius: 12)],
                ),
              ),
            ),
          ),
          Row(
            children: [
              for (final isReg in [false, true])
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => onChanged(isReg),
                    child: Center(
                      child: AnimatedDefaultTextStyle(
                        duration: 200.ms,
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                          color: isReg == register ? Colors.white : AppColors.textMuted,
                        ),
                        child: Text(isReg ? registerLabel : loginLabel),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SocialButton extends StatelessWidget {
  const _SocialButton({
    required this.label,
    required this.leading,
    required this.background,
    required this.foreground,
    required this.onTap,
    this.loading = false,
  });

  final String label;
  final Widget leading;
  final Color background;
  final Color foreground;
  final VoidCallback onTap;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    return PressableScale(
      onTap: loading ? null : onTap,
      child: Container(
        height: 52,
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (loading)
              SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: foreground))
            else
              leading,
            const SizedBox(width: 12),
            Text(
              label,
              style: TextStyle(color: foreground, fontSize: 15, fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
    );
  }
}

/// Google батырмасындағы «G» белгісі (қарапайым, түрлі-түсті градиентсіз).
/// Google-дың түпнұсқа түрлі-түсті «G» белгісі (Sign in with Google брендбугы бойынша).
class _GoogleMark extends StatelessWidget {
  const _GoogleMark();

  static const _svg = '''
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 48 48">
<path fill="#EA4335" d="M24 9.5c3.54 0 6.71 1.22 9.21 3.6l6.85-6.85C35.9 2.38 30.47 0 24 0 14.62 0 6.51 5.38 2.56 13.22l7.98 6.19C12.43 13.72 17.74 9.5 24 9.5z"/>
<path fill="#4285F4" d="M46.98 24.55c0-1.57-.15-3.09-.38-4.55H24v9.02h12.94c-.58 2.96-2.26 5.48-4.78 7.18l7.73 6c4.51-4.18 7.09-10.36 7.09-17.65z"/>
<path fill="#FBBC05" d="M10.53 28.59c-.48-1.45-.76-2.99-.76-4.59s.27-3.14.76-4.59l-7.98-6.19C.92 16.46 0 20.12 0 24c0 3.88.92 7.54 2.56 10.78l7.97-6.19z"/>
<path fill="#34A853" d="M24 48c6.48 0 11.93-2.13 15.89-5.81l-7.73-6c-2.15 1.45-4.92 2.3-8.16 2.3-6.26 0-11.57-4.22-13.47-9.91l-7.98 6.19C6.51 42.62 14.62 48 24 48z"/>
</svg>''';

  @override
  Widget build(BuildContext context) => SvgPicture.string(_svg, width: 20, height: 20);
}

class _GradientButton extends StatelessWidget {
  const _GradientButton({required this.label, required this.onTap, this.loading = false});
  final String label;
  final VoidCallback onTap;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    return PressableScale(
          onTap: loading ? null : onTap,
          child: Container(
            height: 54,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              gradient: AppColors.brandGradient,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(color: AppColors.primary.withValues(alpha: 0.4), blurRadius: 18, offset: const Offset(0, 8)),
              ],
            ),
            child: AnimatedSwitcher(
              duration: 200.ms,
              child: loading
                  ? const SizedBox(
                      key: ValueKey('l'),
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                    )
                  : Text(
                      label,
                      key: ValueKey(label),
                      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: Colors.white),
                    ),
            ),
          ),
        )
        .animate(onPlay: (c) => c.repeat())
        .shimmer(delay: 2500.ms, duration: 1400.ms, color: Colors.white.withValues(alpha: 0.25));
  }
}

/// Артқы фондағы жайлап жылжитын постерлер қабырғасы (TMDB трендтері).
class _PosterWall extends StatefulWidget {
  const _PosterWall();

  @override
  State<_PosterWall> createState() => _PosterWallState();
}

class _PosterWallState extends State<_PosterWall> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(seconds: 60))..repeat();
  List<String> _posters = const [];

  @override
  void initState() {
    super.initState();
    TmdbService.instance
        .trending('en-US')
        .then((list) {
          final urls = list.map((d) => d.poster).whereType<String>().toList();
          if (mounted && urls.length >= 6) setState(() => _posters = urls);
        })
        .catchError((_) {});
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_posters.isEmpty) return const ColoredBox(color: AppColors.background);
    return LayoutBuilder(
      builder: (context, box) {
        const columns = 3;
        const gap = 10.0;
        final colWidth = (box.maxWidth - gap * (columns + 1)) / columns;
        final tile = colWidth * 1.5 + gap;
        return ClipRect(
          child: AnimatedBuilder(
            animation: _c,
            builder: (context, _) => Stack(
              children: [for (var col = 0; col < columns; col++) _column(col, colWidth, tile, gap, box.maxHeight)],
            ),
          ),
        ).animate().fadeIn(duration: 1200.ms);
      },
    );
  }

  Widget _column(int col, double width, double tile, double gap, double height) {
    final items = [for (var i = 0; i < 8; i++) _posters[(i * 3 + col) % _posters.length]];
    final loop = tile * items.length;
    final dir = col.isEven ? -1 : 1;
    final offset = (_c.value * loop * dir) % loop - loop;
    return Positioned(
      left: gap + col * (width + gap),
      top: offset + (col == 1 ? tile / 2 : 0),
      width: width,
      child: Column(
        children: [
          for (var r = 0; r < 3; r++)
            for (final url in items)
              Padding(
                padding: EdgeInsets.only(bottom: gap),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox(width: width, height: width * 1.5, child: NetImage(url)),
                ),
              ),
        ],
      ),
    );
  }
}

/// Жайлап жүзетін түсті жарық дақтар.
class _GlowBlobs extends StatelessWidget {
  const _GlowBlobs();

  Widget _blob(Color color, double size) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      gradient: RadialGradient(colors: [color.withValues(alpha: 0.45), color.withValues(alpha: 0)]),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Stack(
        children: [
          Positioned(
            top: -80,
            left: -60,
            child: _blob(AppColors.primary, 320)
                .animate(onPlay: (c) => c.repeat(reverse: true))
                .move(end: const Offset(60, 80), duration: 7.seconds, curve: Curves.easeInOut),
          ),
          Positioned(
            bottom: -100,
            right: -80,
            child: _blob(AppColors.secondary, 360)
                .animate(onPlay: (c) => c.repeat(reverse: true))
                .move(end: const Offset(-70, -60), duration: 9.seconds, curve: Curves.easeInOut),
          ),
        ],
      ),
    );
  }
}
