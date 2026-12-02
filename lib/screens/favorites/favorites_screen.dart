import 'package:material_ui/material_ui.dart';

import '../../l10n/strings.dart';
import '../../models/models.dart';
import '../../services/store_service.dart';
import '../../widgets/common.dart';

class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key});

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  late Stream<List<Drama>> _stream = StoreService.instance.favorites();

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(s.favorites)),
      body: StreamBuilder<List<Drama>>(
        stream: _stream,
        builder: (context, snap) {
          if (snap.hasError) {
            return ErrorRetry(onRetry: () => setState(() => _stream = StoreService.instance.favorites()));
          }
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final items = snap.data!;
          if (items.isEmpty) {
            return MessageView(
              icon: Icons.favorite_border_rounded,
              title: s.emptyFavorites,
              subtitle: s.emptyFavoritesHint,
            );
          }
          return DramaGrid(dramas: items);
        },
      ),
    );
  }
}
