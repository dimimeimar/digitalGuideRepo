import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../models/exhibit.dart';
import '../models/scan.dart';
import '../repositories/activity_repository.dart';
import '../repositories/auth_repository.dart';
import '../repositories/catalog_repository.dart';

/// Ιστορικό, αγαπημένα και ενδιαφέροντα στη βάση (scans, favorites, user_interests).
/// Φορτώνει όταν συνδεθεί χρήστης και αδειάζει όταν αποσυνδεθεί.
class SupabaseActivityRepository extends ChangeNotifier
    implements ActivityRepository {
  SupabaseActivityRepository(this._client, this._catalog, this._auth) {
    _auth.addListener(_onAuthChanged);
    _onAuthChanged();
  }

  final sb.SupabaseClient _client;
  final CatalogRepository _catalog;
  final AuthRepository _auth;

  String? _loadedFor;
  List<Scan> _history = [];
  Set<String> _interests = {};
  Set<String> _favoriteIds = {};
  Map<String, int> _tagIds = {};

  @override
  List<Scan> get history => List.unmodifiable(_history);

  @override
  Set<String> get interests => Set.unmodifiable(_interests);

  @override
  Set<String> get favoriteIds => Set.unmodifiable(_favoriteIds);

  @override
  void dispose() {
    _auth.removeListener(_onAuthChanged);
    super.dispose();
  }

  void _onAuthChanged() {
    final uid = _auth.currentUser?.id;
    if (uid == _loadedFor) return;
    _loadedFor = uid;
    if (uid == null) {
      _history = [];
      _interests = {};
      _favoriteIds = {};
      notifyListeners();
    } else {
      unawaited(refresh());
    }
  }

  /// Ξαναφορτώνει τα δεδομένα του χρήστη από τη βάση.
  Future<void> refresh() async {
    final uid = _auth.currentUser?.id;
    if (uid == null) return;
    try {
      if (_catalog.exhibits.isEmpty) await _catalog.load();

      final tagRows = await _client.from('tags').select('id, name');
      final tagIds = {
        for (final t in tagRows) t['name'] as String: (t['id'] as num).toInt(),
      };
      final tagNames = {for (final e in tagIds.entries) e.value: e.key};

      final scanRows = await _client
          .from('scans')
          .select('exhibit_id, confidence, scanned_at')
          .eq('user_id', uid)
          .order('scanned_at', ascending: false)
          .limit(200);
      final favoriteRows = await _client
          .from('favorites')
          .select('exhibit_id')
          .eq('user_id', uid);
      final interestRows = await _client
          .from('user_interests')
          .select('tag_id')
          .eq('user_id', uid);

      final history = <Scan>[];
      for (final row in scanRows) {
        final exhibit = _catalog.exhibitById(row['exhibit_id'].toString());
        if (exhibit == null) continue;
        history.add(
          Scan(
            exhibit: exhibit,
            scannedAt: DateTime.parse(row['scanned_at'] as String).toLocal(),
            confidence: (row['confidence'] as num).toDouble(),
          ),
        );
      }

      _tagIds = tagIds;
      _history = history;
      _favoriteIds = {
        for (final row in favoriteRows) row['exhibit_id'].toString(),
      };
      _interests = {
        for (final row in interestRows)
          if (tagNames[(row['tag_id'] as num).toInt()] != null)
            tagNames[(row['tag_id'] as num).toInt()]!,
      };
      notifyListeners();
    } catch (e) {
      debugPrint('Δεν φορτώθηκαν τα δεδομένα χρήστη: $e');
    }
  }

  @override
  Future<void> recordScan(Exhibit exhibit, {double confidence = 1.0}) async {
    final uid = _auth.currentUser?.id;
    if (uid == null) return;
    // Δεν ξαναγράφουμε το ίδιο έκθεμα όσο το βλέπει συνεχόμενα.
    if (_history.isNotEmpty && _history.first.exhibit.id == exhibit.id) return;
    try {
      await _client.from('scans').insert({
        'user_id': uid,
        'exhibit_id': int.parse(exhibit.id),
        'confidence': confidence.clamp(0.0, 1.0),
      });
      _history = [
        Scan(
          exhibit: exhibit,
          scannedAt: DateTime.now(),
          confidence: confidence,
        ),
        ..._history,
      ];
      notifyListeners();
    } catch (e) {
      debugPrint('Δεν αποθηκεύτηκε η σάρωση: $e');
    }
  }

  @override
  Future<void> toggleInterest(String tag) async {
    final uid = _auth.currentUser?.id;
    final tagId = _tagIds[tag];
    if (uid == null || tagId == null) return;
    try {
      if (_interests.contains(tag)) {
        await _client
            .from('user_interests')
            .delete()
            .eq('user_id', uid)
            .eq('tag_id', tagId);
        _interests = {..._interests}..remove(tag);
      } else {
        await _client
            .from('user_interests')
            .insert({'user_id': uid, 'tag_id': tagId});
        _interests = {..._interests, tag};
      }
      notifyListeners();
    } catch (e) {
      debugPrint('Δεν αποθηκεύτηκε το ενδιαφέρον: $e');
    }
  }

  @override
  Future<void> toggleFavorite(String exhibitId) async {
    final uid = _auth.currentUser?.id;
    if (uid == null) return;
    try {
      if (_favoriteIds.contains(exhibitId)) {
        await _client
            .from('favorites')
            .delete()
            .eq('user_id', uid)
            .eq('exhibit_id', int.parse(exhibitId));
        _favoriteIds = {..._favoriteIds}..remove(exhibitId);
      } else {
        await _client.from('favorites').insert({
          'user_id': uid,
          'exhibit_id': int.parse(exhibitId),
        });
        _favoriteIds = {..._favoriteIds, exhibitId};
      }
      notifyListeners();
    } catch (e) {
      debugPrint('Δεν αποθηκεύτηκε το αγαπημένο: $e');
    }
  }
}
