import 'exhibit.dart';

/// Προτεινόμενη διαδρομή επίσκεψης, με σειρά στάσεων.
class VisitPlan {
  const VisitPlan({
    required this.stops,
    required this.visitMinutes,
    required this.walkMinutes,
    required this.walkMeters,
  });

  final List<Exhibit> stops;

  /// Συνολικός χρόνος παραμονής στις στάσεις.
  final int visitMinutes;

  /// Εκτίμηση χρόνου περπατήματος από την είσοδο και ανάμεσα στις στάσεις.
  final int walkMinutes;

  /// Συνολική απόσταση περπατήματος σε μέτρα.
  final double walkMeters;

  int get totalMinutes => visitMinutes + walkMinutes;
  bool get isEmpty => stops.isEmpty;
}
