import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../models/exhibit.dart';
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

  @override
  List<Zone> get zones => _zones;

  @override
  List<Exhibit> get exhibits => _exhibits;

  @override
  List<Obstacle> get obstacles => _obstacles;

  @override
  Future<void> load() async {
    final zoneRows = await _client.from('zones').select().order('id');
    // Τα tags έρχονται εμφωλευμένα: exhibit_tags: [{tags: {name: ...}}]
    final exhibitRows = await _client
        .from('exhibits')
        .select('*, exhibit_tags(tags(name))')
        .eq('is_published', true)
        .order('id');

    _zones = [for (final row in zoneRows) Zone.fromJson(row)];
    _exhibits = [for (final row in exhibitRows) Exhibit.fromJson(_flatten(row))];
    try {
      final obstacleRows = await _client.from('obstacles').select().order('id');
      _obstacles = [for (final row in obstacleRows) Obstacle.fromJson(row)];
    } catch (e) {
      // Ο πίνακας δημιουργείται από το migrations/0002_obstacles.sql.
      debugPrint('Δεν φορτώθηκαν τα εμπόδια: $e');
      _obstacles = const [];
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
