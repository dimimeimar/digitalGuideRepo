import 'package:digital_guide/data/models/connector.dart';
import 'package:digital_guide/data/models/obstacle.dart';
import 'package:digital_guide/data/models/place.dart';
import 'package:digital_guide/data/models/zone.dart';
import 'package:digital_guide/domain/museum_router.dart';
import 'package:flutter_test/flutter_test.dart';

const _ground = Zone(id: 'g', name: 'Ισόγειο', widthM: 20, depthM: 10, level: 0);
const _upper = Zone(id: 'u', name: '1ος όροφος', widthM: 20, depthM: 10, level: 1);

Connector _connector({
  String id = 'c1',
  String kind = 'stairs',
  double extra = 25,
  bool bidirectional = true,
  double fromX = 18,
  double toX = 2,
}) =>
    Connector(
      id: id,
      name: id,
      kind: kind,
      fromZoneId: 'g',
      fromX: fromX,
      fromY: 5,
      toZoneId: 'u',
      toX: toX,
      toY: 5,
      extraM: extra,
      bidirectional: bidirectional,
      accessible: false,
    );

MuseumRouter _router(List<Connector> connectors, {List<Obstacle> obstacles = const []}) =>
    MuseumRouter(
      zones: const [_ground, _upper],
      obstacles: obstacles,
      connectors: connectors,
    );

void main() {
  test('στον ίδιο όροφο η απόσταση είναι σχεδόν η ευθεία', () {
    final router = _router(const []);
    final d = router.distance(const Place('g', 2, 5), const Place('g', 12, 5));
    expect(d, closeTo(10, 1.0));
  });

  test('ανάμεσα σε ορόφους: περπάτημα ως τη σκάλα + σκάλα + περπάτημα', () {
    final router = _router([_connector()]);
    const from = Place('g', 2, 5);
    const to = Place('u', 10, 5);
    // 16 μ. μέχρι τη σκάλα, 25 ισοδύναμα της σκάλας, 8 μ. μετά.
    expect(router.distance(from, to), closeTo(16 + 25 + 8, 2.0));
  });

  test('η αμφίδρομη σκάλα δουλεύει και προς τα κάτω', () {
    final router = _router([_connector()]);
    final d = router.distance(const Place('u', 10, 5), const Place('g', 2, 5));
    expect(d, closeTo(8 + 25 + 16, 2.0));
  });

  test('η κυλιόμενη μίας κατεύθυνσης δεν χρησιμοποιείται ανάποδα', () {
    final router = _router([_connector(kind: 'escalator', bidirectional: false)]);
    const down = Place('g', 2, 5);
    const up = Place('u', 10, 5);
    expect(router.distance(down, up), lessThan(100));
    // Χωρίς άλλη σύνδεση δεν υπάρχει δρόμος προς τα κάτω: ποινή.
    expect(router.distance(up, down), greaterThan(MuseumRouter.unreachablePenalty));
    expect(router.route(up, down), isNull);
  });

  test('διαλέγει τη φθηνότερη σύνδεση (ασανσέρ πολύ μακριά vs σκάλα κοντά)', () {
    final router = _router([
      _connector(id: 'stairs', extra: 25, fromX: 18, toX: 18),
      _connector(id: 'lift', kind: 'elevator', extra: 50, fromX: 4, toX: 4),
    ]);
    // Ξεκινά κοντά στο ασανσέρ (x = 4) και καταλήγει κοντά στο x = 4 πάνω:
    // ασανσέρ 1 + 50 + 1 = 52 μ., ενώ η σκάλα θέλει 15 + 25 + 15 = 55 μ.
    final route = router.route(const Place('g', 3, 5), const Place('u', 3, 5))!;
    final connectorLegs = route.legs.where((l) => l.isConnector).toList();
    expect(connectorLegs.single.connector!.id, 'lift');
  });

  test('η διαδρομή έχει περπάτημα, σύνδεση, περπάτημα και τα μέτρα συμφωνούν', () {
    final router = _router([_connector()]);
    const from = Place('g', 2, 5);
    const to = Place('u', 10, 5);
    final route = router.route(from, to)!;
    expect(route.legs.map((l) => l.isConnector), [false, true, false]);
    expect(route.legs.first.zoneId, 'g');
    expect(route.legs.last.zoneId, 'u');
    expect(route.changesFloor, isTrue);
    expect(route.meters, closeTo(16 + 25 + 8, 0.5));
    expect(route.meters, lessThanOrEqualTo(router.distance(from, to) + 0.5));
  });

  test('ο τοίχος μεγαλώνει την απόσταση στον ίδιο όροφο', () {
    const wall = Obstacle(id: 'w', zoneId: 'g', x: 9, y: 0, w: 1, h: 8);
    final free = _router(const []);
    final blocked = _router(const [], obstacles: const [wall]);
    const a = Place('g', 2, 2);
    const b = Place('g', 16, 2);
    expect(blocked.distance(a, b), greaterThan(free.distance(a, b) + 4));
  });
}
