import 'dart:math' as math;

import '../data/models/obstacle.dart';
import '../data/models/zone.dart';
import 'pathfinder.dart';

/// Αποστάσεις πάνω στη διαδρομή (γύρω από εμπόδια) για μία ζώνη.
///
/// Κρατά cache ανά ζεύγος σημείων, γιατί το πλάνο ζητά τις ίδιες αποστάσεις
/// πολλές φορές. Αν δεν υπάρχει διαδρομή (εμπόδια που κλείνουν τον χώρο),
/// επιστρέφει την ευθεία απόσταση ώστε το πλάνο να μην αποτυγχάνει.
class RouteDistances {
  RouteDistances({required Zone zone, required List<Obstacle> obstacles})
      : _finder = Pathfinder(
          width: zone.widthM,
          depth: zone.depthM,
          obstacles: obstacles,
        );

  final Pathfinder _finder;
  final Map<String, double> _cache = {};

  double between(double x1, double y1, double x2, double y2) {
    final key = '$x1,$y1>$x2,$y2';
    return _cache.putIfAbsent(key, () {
      final path = _finder.findPath(math.Point(x1, y1), math.Point(x2, y2));
      if (path != null) return path.length;
      final dx = x2 - x1;
      final dy = y2 - y1;
      return math.sqrt(dx * dx + dy * dy);
    });
  }
}
