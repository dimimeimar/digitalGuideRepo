import 'package:flutter/foundation.dart';

import '../models/exhibit.dart';
import '../models/scan.dart';
import '../repositories/activity_repository.dart';

/// Ιστορικό, αγαπημένα και ενδιαφέροντα στη μνήμη (χάνονται με το κλείσιμο).
class FakeActivityRepository extends ChangeNotifier
    implements ActivityRepository {
  final List<Scan> _history = [];
  final Set<String> _interests = {};
  final Set<String> _favoriteIds = {};

  @override
  List<Scan> get history => List.unmodifiable(_history);

  @override
  Set<String> get interests => Set.unmodifiable(_interests);

  @override
  Set<String> get favoriteIds => Set.unmodifiable(_favoriteIds);

  @override
  Future<void> recordScan(Exhibit exhibit, {double confidence = 1.0}) async {
    // Δεν ξαναγράφουμε το ίδιο έκθεμα όσο το βλέπει συνεχόμενα.
    if (_history.isNotEmpty && _history.first.exhibit.id == exhibit.id) return;
    _history.insert(
      0,
      Scan(
        exhibit: exhibit,
        scannedAt: DateTime.now(),
        confidence: confidence,
      ),
    );
    notifyListeners();
  }

  @override
  Future<void> toggleInterest(String tag) async {
    if (!_interests.remove(tag)) _interests.add(tag);
    notifyListeners();
  }

  @override
  Future<void> toggleFavorite(String exhibitId) async {
    if (!_favoriteIds.remove(exhibitId)) _favoriteIds.add(exhibitId);
    notifyListeners();
  }
}
