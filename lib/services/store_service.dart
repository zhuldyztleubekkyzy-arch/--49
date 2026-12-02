import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/models.dart';
import 'auth_service.dart';

/// Firestore құрылымы:
///   users/{uid}                         — профиль (name, email, role)
///   users/{uid}/favorites/{tvId}        — таңдаулы
///   users/{uid}/history/{tvId}          — соңғы қаралған серия
///   shows/{tvId}                        — сілтемесі бар дорама (каталогтағы қысқа көшірме)
///   shows/{tvId}/episodes/s{S}e{E}      — VK сілтемесі
///   shows/{tvId}/comments/{id}          — пікірлер
class Comment {
  const Comment({
    required this.id,
    required this.uid,
    required this.userName,
    required this.text,
    required this.rating,
    this.createdAt,
  });

  final String id;
  final String uid;
  final String userName;
  final String text;
  final int rating;
  final DateTime? createdAt;
}

class HistoryItem {
  const HistoryItem(this.drama, this.season, this.episode);
  final Drama drama;
  final int season;
  final int episode;
}

class StoreService {
  StoreService._();
  static final StoreService instance = StoreService._();

  final _db = FirebaseFirestore.instance;
  String? get _uid => FirebaseAuth.instance.currentUser?.uid;

  CollectionReference<Map<String, dynamic>> _userCol(String name) => _db.collection('users').doc(_uid).collection(name);
  DocumentReference<Map<String, dynamic>> _show(int tvId) => _db.collection('shows').doc('$tvId');

  // ---------------- Таңдаулы ----------------
  Stream<List<Drama>> favorites() {
    if (_uid == null) return Stream.value(const []);
    return _userCol('favorites')
        .orderBy('addedAt', descending: true)
        .snapshots()
        .map((s) => s.docs.map((d) => Drama.fromStore(d.data())).toList());
  }

  Stream<bool> isFavorite(int tvId) {
    if (_uid == null) return Stream.value(false);
    return _userCol('favorites').doc('$tvId').snapshots().map((s) => s.exists);
  }

  Future<void> setFavorite(Drama drama, bool value) async {
    if (_uid == null) return;
    final ref = _userCol('favorites').doc('${drama.id}');
    if (value) {
      await ref.set({...drama.toStore(), 'addedAt': FieldValue.serverTimestamp()});
    } else {
      await ref.delete();
    }
  }

  // ---------------- Қарау тарихы ----------------
  Stream<List<HistoryItem>> history() {
    if (_uid == null) return Stream.value(const []);
    return _userCol('history')
        .orderBy('updatedAt', descending: true)
        .limit(20)
        .snapshots()
        .map(
          (s) => s.docs
              .map((d) => HistoryItem(Drama.fromStore(d.data()), asInt(d.data()['season']), asInt(d.data()['episode'])))
              .toList(),
        );
  }

  Future<HistoryItem?> lastWatched(int tvId) async {
    if (_uid == null) return null;
    try {
      final d = await _userCol('history').doc('$tvId').get();
      final m = d.data();
      if (m == null) return null;
      return HistoryItem(Drama.fromStore(m), asInt(m['season']), asInt(m['episode']));
    } catch (_) {
      return null;
    }
  }

  Future<void> saveHistory(Drama drama, int season, int episode) async {
    if (_uid == null) return;
    await _userCol('history').doc('${drama.id}').set({
      ...drama.toStore(),
      'season': season,
      'episode': episode,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  // ---------------- VK сілтемелері ----------------
  /// Дораманың барлық сілтемелері: {"s1e1": "https://vkvideo.ru/video-1_2", ...}
  Stream<Map<String, String>> episodeLinks(int tvId) => _show(tvId)
      .collection('episodes')
      .snapshots()
      .map(
        (s) => {
          for (final d in s.docs)
            if (d.data()['url'] is String) d.id: d.data()['url'] as String,
        },
      );

  /// Сілтемесі бар дорамалар — басты беттегі «Қосымшада қарауға болады» қатары.
  Stream<List<Drama>> showsWithLinks({int limit = 30}) => _db
      .collection('shows')
      .where('linksCount', isGreaterThan: 0)
      .orderBy('linksCount')
      .limit(limit)
      .snapshots()
      .map((s) {
        final list = s.docs.map((d) => (Drama.fromStore(d.data()), d.data()['updatedAt'])).toList()
          ..sort((a, b) {
            final ta = a.$2 is Timestamp ? (a.$2 as Timestamp).millisecondsSinceEpoch : 0;
            final tb = b.$2 is Timestamp ? (b.$2 as Timestamp).millisecondsSinceEpoch : 0;
            return tb.compareTo(ta);
          });
        return list.map((e) => e.$1).toList();
      });

  /// Бір немесе бірнеше серияның сілтемесін сақтау (редактор/әкімші).
  Future<void> saveLinks(Drama drama, Map<String, String> links) async {
    final show = _show(drama.id);
    final episodes = show.collection('episodes');
    final batch = _db.batch();
    links.forEach((key, url) {
      batch.set(episodes.doc(key), {'url': url.trim(), 'updatedAt': FieldValue.serverTimestamp(), 'updatedBy': _uid});
    });
    await batch.commit();
    await _refreshShow(drama);
  }

  Future<void> deleteLink(Drama drama, String key) async {
    await _show(drama.id).collection('episodes').doc(key).delete();
    await _refreshShow(drama);
  }

  Future<void> _refreshShow(Drama drama) async {
    final count = await _show(drama.id).collection('episodes').count().get();
    await _show(drama.id).set({
      ...drama.toStore(),
      'linksCount': count.count ?? 0,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  // ---------------- Пікірлер ----------------
  Stream<List<Comment>> comments(int tvId) => _show(tvId)
      .collection('comments')
      .orderBy('createdAt', descending: true)
      .limit(50)
      .snapshots()
      .map(
        (s) => s.docs.map((d) {
          final m = d.data();
          final ts = m['createdAt'];
          return Comment(
            id: d.id,
            uid: (m['uid'] as String?) ?? '',
            userName: ((m['userName'] as String?)?.trim().isNotEmpty ?? false) ? m['userName'] as String : '?',
            text: (m['text'] as String?) ?? '',
            rating: asInt(m['rating']).clamp(0, 10),
            createdAt: ts is Timestamp ? ts.toDate() : null,
          );
        }).toList(),
      );

  Future<void> addComment(int tvId, AppUser user, String text, int rating) => _show(tvId).collection('comments').add({
    'uid': user.uid,
    'userName': user.name,
    'text': text.trim(),
    'rating': rating,
    'createdAt': FieldValue.serverTimestamp(),
  });

  Future<void> deleteComment(int tvId, String commentId) => _show(tvId).collection('comments').doc(commentId).delete();

  // ---------------- Әкімші ----------------
  Stream<List<AppUser>> users() => _db.collection('users').snapshots().map((s) {
    final docs = s.docs.toList()
      ..sort((a, b) {
        final ta = a.data()['createdAt'], tb = b.data()['createdAt'];
        final ma = ta is Timestamp ? ta.millisecondsSinceEpoch : 0;
        final mb = tb is Timestamp ? tb.millisecondsSinceEpoch : 0;
        return mb.compareTo(ma);
      });
    return docs.map((d) => AppUser.fromDoc(d.id, d.data(), null)).toList();
  });

  Future<void> setRole(String uid, String role) => _db.collection('users').doc(uid).update({'role': role});
}
