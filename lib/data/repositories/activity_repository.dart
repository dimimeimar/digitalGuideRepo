import 'package:flutter/foundation.dart';

import '../models/exhibit.dart';
import '../models/scan.dart';

/// Δεδομένα του χρήστη: ιστορικό σαρώσεων, αγαπημένα, ενδιαφέροντα.
/// Σήμερα: στη μνήμη. Αργότερα: Supabase (scans, favorites, user_interests).
abstract class ActivityRepository implements Listenable {
  /// Νεότερα πρώτα.
  List<Scan> get history;
  Set<String> get interests;
  Set<String> get favoriteIds;

  Future<void> recordScan(Exhibit exhibit, {double confidence = 1.0});
  Future<void> toggleInterest(String tag);
  Future<void> toggleFavorite(String exhibitId);
}
