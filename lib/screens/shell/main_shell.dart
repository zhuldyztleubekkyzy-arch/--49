import 'package:material_ui/material_ui.dart';

import '../../app.dart';
import '../../l10n/strings.dart';
import '../admin/admin_screen.dart';
import '../favorites/favorites_screen.dart';
import '../home/home_screen.dart';
import '../profile/profile_screen.dart';
import '../search/search_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final user = CurrentUser.of(context);
    final lang = s.lang;

    final pages = <Widget>[
      HomeScreen(key: ValueKey('home-$lang')),
      SearchScreen(key: ValueKey('search-$lang')),
      const FavoritesScreen(),
      if (user.isEditor) const AdminScreen(),
      const ProfileScreen(),
    ];
    final destinations = <NavigationDestination>[
      NavigationDestination(
        icon: const Icon(Icons.home_outlined),
        selectedIcon: const Icon(Icons.home_rounded),
        label: s.home,
      ),
      NavigationDestination(
        icon: const Icon(Icons.search),
        selectedIcon: const Icon(Icons.search_rounded),
        label: s.search,
      ),
      NavigationDestination(
        icon: const Icon(Icons.favorite_border),
        selectedIcon: const Icon(Icons.favorite_rounded),
        label: s.favorites,
      ),
      if (user.isEditor)
        NavigationDestination(
          icon: const Icon(Icons.admin_panel_settings_outlined),
          selectedIcon: const Icon(Icons.admin_panel_settings),
          label: s.admin,
        ),
      NavigationDestination(
        icon: const Icon(Icons.person_outline),
        selectedIcon: const Icon(Icons.person),
        label: s.profile,
      ),
    ];

    // Рөл өзгергенде қойындылар саны өзгеруі мүмкін
    final index = _index.clamp(0, pages.length - 1);

    return Scaffold(
      // IndexedStack — қойындылардың күйі сақталады; ауысу анимациясы әр беттің өзінде
      body: IndexedStack(index: index, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: destinations,
      ),
    );
  }
}
