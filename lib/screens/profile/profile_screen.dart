import 'package:material_ui/material_ui.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../app.dart';
import '../../l10n/locale_controller.dart';
import '../../l10n/strings.dart';
import '../../services/auth_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import '../ai/ai_chat_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final user = CurrentUser.of(context);
    final lang = s.lang;

    return Scaffold(
      appBar: AppBar(title: Text(s.profile)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              gradient: LinearGradient(
                colors: [AppColors.primary.withValues(alpha: 0.25), AppColors.secondary.withValues(alpha: 0.2)],
              ),
            ),
            child: Row(
              children: [
                InitialAvatar(user.name, radius: 32),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user.name.isEmpty ? '—' : user.name,
                        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 2),
                      Text(user.email, style: const TextStyle(color: AppColors.textMuted)),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(color: Colors.black26, borderRadius: BorderRadius.circular(20)),
                        child: Text(
                          s.roleName(user.role),
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Text(s.language, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          SegmentedButton<String>(
            showSelectedIcon: false,
            segments: [
              for (final code in S.supportedLanguages) ButtonSegment(value: code, label: Text(S.languageNames[code]!)),
            ],
            selected: {lang},
            onSelectionChanged: (v) => LocaleController.instance.setLanguage(v.first),
          ),
          const SizedBox(height: 24),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.auto_awesome, color: AppColors.primary),
                  title: Text(s.aiAssistant),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AiChatScreen())),
                ),
                const Divider(height: 1, indent: 16, endIndent: 16),
                ListTile(
                  leading: const Icon(Icons.info_outline),
                  title: Text(s.about),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => showAboutDialog(
                    context: context,
                    applicationName: 'Dorama Alem',
                    applicationVersion: '2.0.0',
                    applicationIcon: const Icon(Icons.live_tv_rounded, color: AppColors.primary, size: 40),
                    children: [Text(s.tmdbNotice)],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(foregroundColor: AppColors.primary),
            onPressed: () => AuthService.instance.signOut(),
            icon: const Icon(Icons.logout),
            label: Text(s.logout),
          ),
        ].animate(interval: 70.ms).fadeIn(duration: 350.ms).slideY(begin: 0.12, curve: Curves.easeOutCubic),
      ),
    );
  }
}
