import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_animate/flutter_animate.dart';

import 'l10n/locale_controller.dart';
import 'l10n/strings.dart';
import 'screens/auth/login_screen.dart';
import 'screens/shell/main_shell.dart';
import 'services/auth_service.dart';
import 'theme/app_theme.dart';

class DoramaAlemApp extends StatelessWidget {
  const DoramaAlemApp({super.key});

  @override
  Widget build(BuildContext context) {
    final locale = LocaleController.instance;
    return ListenableBuilder(
      listenable: locale,
      builder: (context, _) => MaterialApp(
        title: 'Dorama Alem',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark,
        darkTheme: AppTheme.dark,
        themeMode: ThemeMode.dark,
        locale: locale.locale,
        supportedLocales: S.supportedLanguages.map(Locale.new).toList(),
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        // CurrentUser — Navigator-дан жоғары: push арқылы ашылған экрандар да (дорама, актер, плеер) рөлді көреді.
        builder: (context, child) => _UserScope(child: child ?? const SizedBox.shrink()),
        home: const AuthGate(),
      ),
    );
  }
}

/// Ағымдағы пайдаланушыны (рөлімен бірге) барлық экрандарға береді.
class CurrentUser extends InheritedWidget {
  const CurrentUser({super.key, required this.user, required super.child});
  final AppUser user;

  /// Пайдаланушы табылмаса (мысалы, профиль әлі жүктелмесе) — қарапайым көрермен ретінде.
  static AppUser of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<CurrentUser>()?.user ??
      const AppUser(uid: '', email: '', name: '', role: 'viewer');

  static AppUser? maybeOf(BuildContext context) => context.dependOnInheritedWidgetOfExactType<CurrentUser>()?.user;

  @override
  bool updateShouldNotify(CurrentUser old) =>
      old.user.uid != user.uid || old.user.role != user.role || old.user.name != user.name;
}

/// Кірген пайдаланушыны (рөлімен) бүкіл қосымшаға береді.
class _UserScope extends StatelessWidget {
  const _UserScope({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final auth = AuthService.instance;
    return StreamBuilder<User?>(
      stream: auth.authChanges,
      builder: (context, snap) {
        final user = snap.data;
        if (user == null) return child;
        return StreamBuilder<AppUser>(
          key: ValueKey(user.uid),
          stream: auth.profile(user),
          builder: (context, profile) =>
              CurrentUser(user: profile.data ?? AppUser.fromDoc(user.uid, null, user), child: child),
        );
      },
    );
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = AuthService.instance;
    return StreamBuilder<User?>(
      stream: auth.authChanges,
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) return const _Splash();
        final user = snap.data;
        if (user == null) return const LoginScreen();
        // Рөл Firestore-дан тікелей оқылады: әкімші рөлді өзгертсе, экран бірден жаңарады.
        return StreamBuilder<AppUser>(
          key: ValueKey(user.uid),
          stream: auth.profile(user),
          builder: (context, profile) {
            final appUser = profile.data ?? AppUser.fromDoc(user.uid, null, user);
            if (!profile.hasData && !profile.hasError) return const _Splash();
            return CurrentUser(user: appUser, child: const MainShell());
          },
        );
      },
    );
  }
}

class _Splash extends StatelessWidget {
  const _Splash();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ShaderMask(
                  shaderCallback: (r) => AppColors.brandGradient.createShader(r),
                  child: const Icon(Icons.live_tv_rounded, size: 72, color: Colors.white),
                )
                .animate(onPlay: (c) => c.repeat(reverse: true))
                .scaleXY(begin: 0.92, end: 1.08, duration: 900.ms, curve: Curves.easeInOut),
            const SizedBox(height: 16),
            const SizedBox(width: 28, height: 28, child: CircularProgressIndicator(strokeWidth: 2.5)),
          ],
        ),
      ),
    );
  }
}
