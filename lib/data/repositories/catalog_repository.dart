import 'package:flutter/foundation.dart';

import '../models/connector.dart';
import '../models/exhibit.dart';
import '../models/facility.dart';
import '../models/obstacle.dart';
import '../models/zone.dart';

/// Ο κατάλογος εκθεμάτων και ζωνών, μόνο για ανάγνωση από την εφαρμογή.
/// Σήμερα: JSON στα assets. Αργότερα: Supabase.
abstract class CatalogRepository implements Listenable {
  List<Zone> get zones;
  List<Exhibit> get exhibits;

  /// Εμπόδια της κάτοψης, για τον υπολογισμό διαδρομής.
  List<Obstacle> get obstacles;

  /// Παροχές (είσοδος, WC, καφέ, ...) και κάθετες συνδέσεις ανάμεσα στους ορόφους.
  List<Facility> get facilities;
  List<Connector> get connectors;

  /// Φορτώνει τα δεδομένα. Καλείται μία φορά στην εκκίνηση.
  Future<void> load();

  Exhibit? exhibitById(String id);

  /// Το όνομα της ζώνης, ή το id αν δεν βρεθεί.
  String zoneName(String zoneId);
}

extension CatalogQueries on CatalogRepository {
  /// Η είσοδος του μουσείου, ή null αν ο κατάλογος δεν έχει.
  Facility? get entrance {
    for (final f in facilities) {
      if (f.isEntrance) return f;
    }
    return null;
  }

  Zone? zoneById(String id) {
    for (final z in zones) {
      if (z.id == id) return z;
    }
    return null;
  }
}
