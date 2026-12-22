import 'dart:math' as math;

import 'package:digital_guide/data/models/obstacle.dart';
import 'package:digital_guide/domain/pathfinder.dart';
import 'package:flutter_test/flutter_test.dart';

Obstacle box(double x, double y, double w, double h) =>
    Obstacle(id: 'o', zoneId: 'z1', x: x, y: y, w: w, h: h);

math.Point<double> pt(double x, double y) => math.Point(x, y);

void main() {
  test('σε ανοιχτό χώρο η διαδρομή είναι σχεδόν ευθεία', () {
    final finder = Pathfinder(width: 10, depth: 10, obstacles: const []);
    final path = finder.findPath(pt(1, 1), pt(9, 9))!;
    expect(path.length, closeTo(math.sqrt(128), 1.2));
  });

  test('ελεύθερη ευθεία έχει μόνο αφετηρία και στόχο, χωρίς στροφές', () {
    final finder = Pathfinder(width: 10, depth: 10, obstacles: const []);
    final path = finder.findPath(pt(1, 1), pt(9, 5))!;
    expect(path.points, [pt(1, 1), pt(9, 5)]);
    expect(path.length, closeTo(pt(1, 1).distanceTo(pt(9, 5)), 1e-9));
  });

  test('κάνει κύκλο γύρω από τοίχο', () {
    final finder = Pathfinder(
      width: 10,
      depth: 10,
      obstacles: [box(5, 0, 0.5, 8)],
    );
    final path = finder.findPath(pt(2, 4), pt(8, 4))!;
    expect(path.length, greaterThan(9));
    expect(path.points.any((p) => p.y > 8), isTrue);
    expect(path.points.first, pt(2, 4));
    expect(path.points.last, pt(8, 4));
  });

  test('επιστρέφει null όταν ο τοίχος κόβει όλο τον χώρο', () {
    final finder = Pathfinder(
      width: 10,
      depth: 10,
      obstacles: [box(5, 0, 0.5, 10)],
    );
    expect(finder.findPath(pt(2, 4), pt(8, 4)), isNull);
  });

  test('στόχος μέσα σε εμπόδιο καταλήγει δίπλα του', () {
    final finder = Pathfinder(
      width: 10,
      depth: 10,
      obstacles: [box(4, 4, 2, 2)],
    );
    final path = finder.findPath(pt(1, 1), pt(5, 5))!;
    expect(path.points.last, pt(5, 5));
    final beforeLast = path.points[path.points.length - 2];
    expect(beforeLast.distanceTo(pt(5, 5)), lessThan(3));
  });

  test('ίδιο σημείο δίνει διαδρομή μηδενικού μήκους', () {
    final finder = Pathfinder(width: 10, depth: 10, obstacles: const []);
    final path = finder.findPath(pt(3, 3), pt(3, 3))!;
    expect(path.length, 0);
  });

  group('distanceField', () {
    test('σε ανοιχτό χώρο είναι κοντά στην ευθεία (το πλέγμα φέρνει έως ~8% παραπάνω)', () {
      final finder = Pathfinder(width: 10, depth: 10, obstacles: const []);
      final field = finder.distanceField(pt(1, 1))!;
      final straight = pt(1, 1).distanceTo(pt(9, 5));
      final d = field.at(9, 5);
      expect(d, greaterThanOrEqualTo(straight - 0.01));
      expect(d, lessThan(straight * 1.1 + 1));
    });

    test('συμφωνεί με τη διαδρομή του A* γύρω από τοίχο', () {
      final finder = Pathfinder(
        width: 10,
        depth: 10,
        obstacles: [box(5, 0, 0.5, 8)],
      );
      final path = finder.findPath(pt(2, 4), pt(8, 4))!;
      final d = finder.distanceField(pt(2, 4))!.at(8, 4);
      // Η εξομαλυνμένη διαδρομή είναι ίση ή λίγο συντομότερη από την απόσταση στο πλέγμα.
      expect(d, greaterThanOrEqualTo(path.length - 0.01));
      expect(d, lessThan(path.length * 1.15 + 1));
    });

    test('επιστρέφει άπειρο όταν ο τοίχος κόβει όλο τον χώρο', () {
      final finder = Pathfinder(
        width: 10,
        depth: 10,
        obstacles: [box(5, 0, 0.5, 10)],
      );
      final field = finder.distanceField(pt(2, 4))!;
      expect(field.at(8, 4).isInfinite, isTrue);
    });
  });
}
