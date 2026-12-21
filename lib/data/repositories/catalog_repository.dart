import 'package:flutter/foundation.dart';

import '../models/exhibit.dart';
import '../models/obstacle.dart';
import '../models/zone.dart';

/// Ο κατάλογος εκθεμάτων και ζωνών, μόνο για ανάγνωση από την εφαρμογή.
/// Σήμερα: JSON στα assets. Αργότερα: Supabase.
abstract class CatalogRepository implements Listenable {
  List<Zone> get zones;
  List<Exhibit> get exhibits;

  /// Εμπόδια της κάτοψης, για τον υπολογισμό διαδρομής.
  List<Obstacle> get obstacles;

  /// Φορτώνει τα δεδομένα. Καλείται μία φορά στην εκκίνηση.
  Future<void> load();

  Exhibit? exhibitById(String id);

  /// Το όνομα της ζώνης, ή το id αν δεν βρεθεί.
  String zoneName(String zoneId);
}
