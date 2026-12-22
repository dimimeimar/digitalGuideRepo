import 'package:digital_guide/data/models/exhibit.dart';

/// Μικρός κατάλογος στη μνήμη, ώστε τα τεστ να μη διαβάζουν αρχεία.
const _zonesJson = '''
{"zones": [{"id": "z1", "name": "Αίθουσα Τεστ", "width_m": 10, "depth_m": 10}]}
''';

const _exhibitsJson = '''
{"exhibits": [
  {"id": "e1", "zone_id": "z1", "kind": "exhibit", "title": "Έκθεμα 1",
   "creator": "Δημιουργός", "period": "", "description": "Περιγραφή",
   "pos_x": 3, "pos_y": 4, "visit_minutes": 5, "tags": ["A"]},
  {"id": "b1", "zone_id": "z1", "kind": "booth", "title": "Booth 1",
   "creator": "Φορέας", "description": "Περιγραφή",
   "pos_x": 6, "pos_y": 8, "visit_minutes": 5, "tags": ["B"]}
]}
''';

const _obstaclesJson = '{"obstacles": []}';

const _facilitiesJson = '{"facilities": []}';
const _connectorsJson = '{"connectors": []}';

Future<String> fixtureLoader(String path) async {
  if (path.endsWith('zones.json')) return _zonesJson;
  if (path.endsWith('obstacles.json')) return _obstaclesJson;
  if (path.endsWith('facilities.json')) return _facilitiesJson;
  if (path.endsWith('connectors.json')) return _connectorsJson;
  return _exhibitsJson;
}

Exhibit makeExhibit(
  String id, {
  Set<String> tags = const {},
  double x = 0,
  double y = 0,
  int minutes = 10,
}) =>
    Exhibit(
      id: id,
      zoneId: 'z1',
      kind: ExhibitKind.exhibit,
      title: id,
      creator: '',
      period: '',
      description: '',
      posX: x,
      posY: y,
      visitMinutes: minutes,
      tags: tags,
    );
