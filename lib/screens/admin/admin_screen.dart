import 'package:material_ui/material_ui.dart';

import '../../app.dart';
import '../../l10n/strings.dart';
import '../../models/models.dart';
import '../../services/auth_service.dart';
import '../../services/store_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import '../search/search_screen.dart';

/// Басқару: әкімшіге — статистика, пайдаланушылар, сілтемелер;
/// редакторға — тек VK сілтемелері.
class AdminScreen extends StatelessWidget {
  const AdminScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final user = CurrentUser.of(context);
    final tabs = <(String, Widget)>[
      (s.manageLinks, const _LinksTab()),
      if (user.isAdmin) (s.users, const _UsersTab()),
      if (user.isAdmin) (s.statistics, const _StatsTab()),
    ];
    return DefaultTabController(
      key: ValueKey(tabs.length),
      length: tabs.length,
      child: Scaffold(
        appBar: AppBar(
          title: Text(s.admin),
          bottom: TabBar(
            indicatorColor: AppColors.primary,
            labelColor: AppColors.text,
            unselectedLabelColor: AppColors.textMuted,
            tabs: [for (final t in tabs) Tab(text: t.$1)],
          ),
        ),
        body: TabBarView(children: [for (final t in tabs) t.$2]),
      ),
    );
  }
}

class _LinksTab extends StatefulWidget {
  const _LinksTab();

  @override
  State<_LinksTab> createState() => _LinksTabState();
}

class _LinksTabState extends State<_LinksTab> {
  final _stream = StoreService.instance.showsWithLinks(limit: 200);

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return StreamBuilder<List<Drama>>(
      stream: _stream,
      builder: (context, snap) {
        final shows = snap.data ?? const [];
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(14)),
              child: Row(
                children: [
                  const Icon(Icons.tips_and_updates_outlined, color: AppColors.gold),
                  const SizedBox(width: 12),
                  Expanded(child: Text(s.manageLinksHint, style: const TextStyle(height: 1.4))),
                ],
              ),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SearchScreen())),
              icon: const Icon(Icons.search),
              label: Text(s.search),
            ),
            SectionHeader('${s.showsWithLinks} (${shows.length})', padding: const EdgeInsets.fromLTRB(0, 22, 0, 10)),
            if (snap.connectionState == ConnectionState.waiting) const Center(child: CircularProgressIndicator()),
            for (final d in shows)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Card(
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    leading: ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: SizedBox(width: 40, height: 60, child: NetImage(d.poster)),
                    ),
                    title: Text(d.name, maxLines: 2, overflow: TextOverflow.ellipsis),
                    subtitle: d.year == null ? null : Text(d.year!),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => openDrama(context, d),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _UsersTab extends StatefulWidget {
  const _UsersTab();

  @override
  State<_UsersTab> createState() => _UsersTabState();
}

class _UsersTabState extends State<_UsersTab> {
  final _stream = StoreService.instance.users();

  Future<void> _setRole(AppUser u, String role) async {
    final s = S.of(context);
    try {
      await StoreService.instance.setRole(u.uid, role);
      if (mounted) showSnack(context, s.roleChanged);
    } catch (_) {
      if (mounted) showSnack(context, s.errGeneric);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final me = CurrentUser.of(context);
    return StreamBuilder<List<AppUser>>(
      stream: _stream,
      builder: (context, snap) {
        if (snap.hasError) return MessageView(icon: Icons.lock_outline, title: s.errGeneric);
        if (!snap.hasData) return const Center(child: CircularProgressIndicator());
        final users = snap.data!;
        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: users.length,
          separatorBuilder: (_, _) => const SizedBox(height: 8),
          itemBuilder: (_, i) {
            final u = users[i];
            return Card(
              child: ListTile(
                leading: InitialAvatar(u.name),
                title: Text(u.name.isEmpty ? u.email : u.name),
                subtitle: Text(u.email, maxLines: 1, overflow: TextOverflow.ellipsis),
                trailing: PopupMenuButton<String>(
                  enabled: u.uid != me.uid, // өз рөлін алып тастамау үшін
                  initialValue: u.role,
                  onSelected: (r) => _setRole(u, r),
                  itemBuilder: (_) => [
                    for (final r in const ['viewer', 'editor', 'admin'])
                      CheckedPopupMenuItem(value: r, checked: r == u.role, child: Text(s.roleName(r))),
                  ],
                  child: Chip(
                    label: Text(s.roleName(u.role)),
                    backgroundColor: switch (u.role) {
                      'admin' => AppColors.primary.withValues(alpha: 0.3),
                      'editor' => AppColors.secondary.withValues(alpha: 0.3),
                      _ => AppColors.surfaceHigh,
                    },
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _StatsTab extends StatefulWidget {
  const _StatsTab();

  @override
  State<_StatsTab> createState() => _StatsTabState();
}

class _StatsTabState extends State<_StatsTab> {
  final _users = StoreService.instance.users();
  final _shows = StoreService.instance.showsWithLinks(limit: 1000);

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return StreamBuilder<List<AppUser>>(
      stream: _users,
      builder: (context, usersSnap) => StreamBuilder<List<Drama>>(
        stream: _shows,
        builder: (context, showsSnap) {
          final users = usersSnap.data ?? const [];
          final cards = [
            (s.users, users.length, Icons.people_alt_outlined, AppColors.secondary),
            (
              s.roleName('admin'),
              users.where((u) => u.role == 'admin').length,
              Icons.shield_outlined,
              AppColors.primary,
            ),
            (s.roleName('editor'), users.where((u) => u.role == 'editor').length, Icons.edit_outlined, AppColors.gold),
            (
              s.roleName('viewer'),
              users.where((u) => u.role == 'viewer').length,
              Icons.visibility_outlined,
              AppColors.success,
            ),
            (s.showsWithLinks, showsSnap.data?.length ?? 0, Icons.play_circle_outline, AppColors.primary),
          ];
          return GridView.count(
            padding: const EdgeInsets.all(16),
            crossAxisCount: 2,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1.35,
            children: [
              for (final c in cards)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(c.$3, color: c.$4),
                        const Spacer(),
                        Text(
                          '${c.$2}',
                          style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900, color: c.$4),
                        ),
                        Text(c.$1, maxLines: 2, style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
                      ],
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
