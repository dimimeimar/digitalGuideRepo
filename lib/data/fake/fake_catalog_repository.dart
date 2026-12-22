import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;

import '../models/connector.dart';
import '../models/exhibit.dart';
import '../models/facility.dart';
import '../models/obstacle.dart';
import '../models/zone.dart';
import '../repositories/catalog_repository.dart';

typedef AssetLoader = Future<String> Function(String path);

/// Φορτώνει τον κατάλογο από τα JSON στο assets/data.
class FakeCatalogRepository extends ChangeNotifier
    implements CatalogRepository {
  /// Το `loader` αλλάζει μόνο στα τεστ, για να μη διαβάζουμε αρχεία.
  FakeCatalogRepository({AssetLoader? loader})
      : _loader = loader ?? ((path) => rootBundle.loadString(path));

  final AssetLoader _loader;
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

  @override
  Future<void> load() async {
    final zonesJson = jsonDecode(await _loader('assets/data/zones.json'))
        as Map<String, dynamic>;
    final exhibitsJson = jsonDecode(await _loader('assets/data/exhibits.json'))
        as Map<String, dynamic>;
    final obstaclesJson = jsonDecode(await _loader('assets/data/obstacles.json'))
        as Map<String, dynamic>;
    _zones = [
      for (final z in zonesJson['zones'] as List<dynamic>)
        Zone.fromJson(z as Map<String, dynamic>),
    ];
    _exhibits = [
      for (final e in exhibitsJson['exhibits'] as List<dynamic>)
        Exhibit.fromJson(e as Map<String, dynamic>),
    ];
    _obstacles = [
      for (final o in obstaclesJson['obstacles'] as List<dynamic>)
        Obstacle.fromJson(o as Map<String, dynamic>),
    ];
    final facilitiesJson = jsonDecode(await _loader('assets/data/facilities.json'))
        as Map<String, dynamic>;
    final connectorsJson = jsonDecode(await _loader('assets/data/connectors.json'))
        as Map<String, dynamic>;
    _facilities = [
      for (final f in (facilitiesJson['facilities'] as List<dynamic>?) ?? const [])
        Facility.fromJson(f as Map<String, dynamic>),
    ];
    _connectors = [
      for (final c in (connectorsJson['connectors'] as List<dynamic>?) ?? const [])
        Connector.fromJson(c as Map<String, dynamic>),
    ];
    notifyListeners();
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
