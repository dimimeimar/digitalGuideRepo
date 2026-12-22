import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../models/connector.dart';
import '../models/exhibit.dart';
import '../models/facility.dart';
import '../models/obstacle.dart';
import '../models/zone.dart';
import '../repositories/catalog_repository.dart';

/// Ο κατάλογος από τη βάση. Διαβάζεται και χωρίς σύνδεση (δείτε τα policies στο SQL).
class SupabaseCatalogRepository extends ChangeNotifier
    implements CatalogRepository {
  SupabaseCatalogRepository(this._client);

  final sb.SupabaseClient _client;
  List<Zone> _zones = const [];
  List<Exhibit> _exhibits = const [];
  List<Obstacle> _obstacles = const [];
  List<Facility> _facilities = const [];
  List<Connector> _connectors = const [];

  @override
  List<Zone> get zones => _zones;

  @override
  List<Exhibit> get exhibits => _exhibits;

  @override
  List<Obstacle> get obstacles => _obstacles;

  @override
  List<Facility> get facilities => _facilities;

  @override
  List<Connector> get connectors => _connectors;

  /// Το Supabase επιστρέφει το πολύ 1000 γραμμές ανά αίτημα. Τα εμπόδια του μουσείου
  /// είναι πάνω από 1000, οπότε διαβάζουμε σελίδες μέχρι να τελειώσουν.
  Future<List<Map<String, dynamic>>> _selectAll(String table) async {
    const pageSize = 1000;
    final rows = <Map<String, dynamic>>[];
    for (var from = 0;; from += pageSize) {
      final page = await _client
          .from(table)
          .select()
          .order('id')
          .range(from, from + pageSize - 1);
      rows.addAll(page);
      if (page.length < pageSize) break;
    }
    return rows;
  }

  @override
  Future<void> load() async {
    final zoneRows = await _client.from('zones').select().order('level');
    // Τα tags έρχονται εμφωλευμένα: exhibit_tags: [{tags: {name: ...}}]
    final exhibitRows = await _client
        .from('exhibits')
        .select('*, exhibit_tags(tags(name))')
        .eq('is_published', true)
        .order('id');

    _zones = [for (final row in zoneRows) Zone.fromJson(row)];
    _exhibits = [for (final row in exhibitRows) Exhibit.fromJson(_flatten(row))];
    try {
      final obstacleRows = await _selectAll('obstacles');
      _obstacles = [for (final row in obstacleRows) Obstacle.fromJson(row)];
    } catch (e) {
      // Ο πίνακας δημιουργείται από το migrations/0002_obstacles.sql.
      debugPrint('Δεν φορτώθηκαν τα εμπόδια: $e');
      _obstacles = const [];
    }
    try {
      _facilities = [
        for (final row in await _selectAll('facilities')) Facility.fromJson(row),
      ];
      _connectors = [
        for (final row in await _selectAll('connectors')) Connector.fromJson(row),
      ];
    } catch (e) {
      // Οι πίνακες δημιουργούνται από το migrations/0003_museum.sql.
      debugPrint('Δεν φορτώθηκαν παροχές και συνδέσεις: $e');
      _facilities = const [];
      _connectors = const [];
    }
    notifyListeners();
  }

  /// Μετατρέπει τη γραμμή της βάσης στη μορφή που διαβάζει το Exhibit.fromJson.
  Map<String, dynamic> _flatten(Map<String, dynamic> row) {
    final links = (row['exhibit_tags'] as List<dynamic>?) ?? const [];
    return {
      ...row,
      'tags': [
        for (final link in links)
          ((link as Map<String, dynamic>)['tags']
              as Map<String, dynamic>)['name'],
      ],
    };
  }

  @override
  Exhibit? exhibitById(String id) {
    for (final e in _exhibits) {
      if (e.id == id) return e;
    }
    return null;
  }

  @override
  String zoneName(String zoneId) {
    for (final z in _zones) {
      if (z.id == zoneId) return z.name;
    }
    return zoneId;
  }
}
