import 'package:digital_guide/data/models/obstacle.dart';
import 'package:digital_guide/data/models/place.dart';
import 'package:digital_guide/data/models/scan.dart';
import 'package:digital_guide/data/models/zone.dart';
import 'package:digital_guide/domain/museum_router.dart';
import 'package:digital_guide/domain/recommender.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fixtures.dart';

void main() {
  const recommender = Recommender();

  group('recommend', () {
    final a = makeExhibit('a', tags: {'A'});
    final b = makeExhibit('b', tags: {'B'});
    final c = makeExhibit('c', tags: {'A', 'B'});

    test('βάζει πρώτα όσα ταιριάζουν στα ενδιαφέροντα', () {
      final result = recommender.recommend(
        [a, b, c],
        interests: {'B'},
        history: const [],
      );
      expect(result.map((e) => e.id), ['b', 'c', 'a']);
    });

    test('δεν προτείνει ό,τι έχει ήδη δει', () {
      final result = recommender.recommend(
        [a, b, c],
        interests: {'B'},
        history: [Scan(exhibit: a, scannedAt: DateTime(2026, 12, 21))],
      );
      expect(result.map((e) => e.id), ['c', 'b']);
    });
  });

  group('buildPlan', () {
    test('χωράει μέσα στον χρόνο και ξεκινά από το πιο κοντινό', () {
      final far = makeExhibit('far', x: 12);
      final near = makeExhibit('near', x: 6);
      final plan = recommender.buildPlan(
        [far, near],
        availableMinutes: 25,
        interests: {},
        history: const [],
      );
      expect(plan.stops.map((e) => e.id), ['near', 'far']);
      expect(plan.totalMinutes, lessThanOrEqualTo(25));
    });

    test('αφαιρεί έκθεμα όταν το περπάτημα δεν χωράει', () {
      final a = makeExhibit('a', y: 60);
      final b = makeExhibit('b', y: 120);
      final plan = recommender.buildPlan(
        [a, b],
        availableMinutes: 20,
        interests: {},
        history: const [],
      );
      expect(plan.stops.map((e) => e.id), ['a']);
      expect(plan.totalMinutes, lessThanOrEqualTo(20));
    });

    test('επιστρέφει άδειο πλάνο όταν δεν χωράει τίποτα', () {
      final plan = recommender.buildPlan(
        [makeExhibit('a')],
        availableMinutes: 5,
        interests: {},
        history: const [],
      );
      expect(plan.isEmpty, isTrue);
    });
  });

  group('buildPlan με απόσταση διαδρομής', () {
    test('η σειρά και τα μέτρα ακολουθούν τη δοσμένη απόσταση, όχι την ευθεία', () {
      // Ευθεία: το "a" είναι πιο κοντινό. Στη διαδρομή όμως το "b" είναι.
      final a = makeExhibit('a', x: 3);
      final b = makeExhibit('b', x: 6);
      double fake(Place from, Place to) {
        final straight = Recommender.straightLine(from, to);
        // Ο δρόμος προς το "a" (x = 3) έχει στροφή +20 μ.
        final toA = to.x == 3 || from.x == 3;
        return toA ? straight + 20 : straight;
      }

      final plan = recommender.buildPlan(
        [a, b],
        availableMinutes: 60,
        interests: const {},
        history: const [],
        distance: fake,
      );
      expect(plan.stops.map((e) => e.id), ['b', 'a']);
      // 0->6 (6) + 6->3 (3 + 20) = 29 μέτρα.
      expect(plan.walkMeters, closeTo(29, 1e-9));
    });

    test('με εμπόδιο το περπάτημα βγαίνει μεγαλύτερο από την ευθεία', () {
      const zone = Zone(id: 'z1', name: 'Τεστ', widthM: 20, depthM: 10);
      const wall = Obstacle(id: 'w', zoneId: 'z1', x: 9, y: 0, w: 1, h: 8);
      final target = makeExhibit('t', x: 15, y: 2, minutes: 5);
      final routes = _router(zone, [wall]);

      final straight = recommender.buildPlan(
        [target],
        availableMinutes: 60,
        interests: const {},
        history: const [],
      );
      final real = recommender.buildPlan(
        [target],
        availableMinutes: 60,
        interests: const {},
        history: const [],
        distance: routes.distance,
        start: const Place('z1', 0, 0),
      );
      expect(real.walkMeters, greaterThan(straight.walkMeters + 3));
    });

    test('αν το πλάνο δεν χωράει λόγω διαδρομής, αφαιρείται έκθεμα', () {
      // Στενή, μακριά αίθουσα: ο τοίχος αναγκάζει σε μεγάλη παράκαμψη.
      const zone = Zone(id: 'z1', name: 'Τεστ', widthM: 40, depthM: 100);
      const wall = Obstacle(id: 'w', zoneId: 'z1', x: 19, y: 0, w: 2, h: 90);
      final near = makeExhibit('near', x: 10, y: 5, minutes: 5, tags: {'A'});
      final behind = makeExhibit('behind', x: 30, y: 5, minutes: 5);
      final routes = _router(zone, [wall]);

      // Σε ευθεία χωράνε και τα δύο (5 + 5 + 1 λεπτό περπάτημα).
      final straight = recommender.buildPlan(
        [near, behind],
        availableMinutes: 12,
        interests: {'A'},
        history: const [],
      );
      expect(straight.stops.length, 2);

      // Με την παράκαμψη το περπάτημα ξεπερνά τα 12 λεπτά, άρα φεύγει το λιγότερο συναφές.
      final real = recommender.buildPlan(
        [near, behind],
        availableMinutes: 12,
        interests: {'A'},
        history: const [],
        distance: routes.distance,
        start: const Place('z1', 0, 0),
      );
      expect(real.stops.map((e) => e.id), ['near']);
      expect(real.totalMinutes, lessThanOrEqualTo(12));
    });
  });

  test('MuseumRouter: ίδια ζεύγη δίνουν ίδια απόσταση και είναι συμμετρικά περίπου', () {
    const zone = Zone(id: 'z1', name: 'Τεστ', widthM: 20, depthM: 10);
    final routes = _router(zone, const []);
    const a = Place('z1', 1, 1);
    const b = Place('z1', 10, 5);
    final d1 = routes.distance(a, b);
    final d2 = routes.distance(a, b);
    final back = routes.distance(b, a);
    expect(d1, d2);
    expect(back, closeTo(d1, 0.5));
  });
}

MuseumRouter _router(Zone zone, List<Obstacle> obstacles) => MuseumRouter(
      zones: [zone],
      obstacles: obstacles,
      connectors: const [],
    );
