import 'package:digital_guide/data/models/scan.dart';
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
}
