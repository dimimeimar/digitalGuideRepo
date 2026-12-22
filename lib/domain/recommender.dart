import 'dart:math' as math;

import '../data/models/exhibit.dart';
import '../data/models/place.dart';
import '../data/models/scan.dart';
import '../data/models/visit_plan.dart';

/// Απόσταση σε μέτρα ανάμεσα σε δύο σημεία του μουσείου (ίσως σε διαφορετικούς ορόφους).
typedef DistanceFn = double Function(Place a, Place b);

/// Προτάσεις και πλάνο επίσκεψης. Καθαρές συναρτήσεις, χωρίς εξάρτηση από UI ή βάση,
/// ώστε να τεστάρονται εύκολα και να μένουν ίδιες όταν μπει το Supabase.
class Recommender {
  const Recommender();

  /// Μέτρα ανά λεπτό (περίπου 3.6 km/h, αίθουσα με κόσμο).
  static const double walkingMetersPerMinute = 60;

  /// Αφετηρία όταν δεν δοθεί άλλη: η γωνία (0, 0). Στο μουσείο δίνεται η είσοδος.
  static const Place defaultStart = Place('', 0, 0);

  /// Βαθμός συνάφειας: 2 πόντοι ανά κοινό ενδιαφέρον, 1 ανά κοινό tag με κάθε έκθεμα του ιστορικού.
  int score(
    Exhibit exhibit, {
    required Set<String> interests,
    required List<Scan> history,
  }) {
    var score = exhibit.tags.intersection(interests).length * 2;
    for (final scan in history) {
      score += exhibit.tags.intersection(scan.exhibit.tags).length;
    }
    return score;
  }

  List<Exhibit> _rank(
    Iterable<Exhibit> exhibits, {
    required Set<String> interests,
    required List<Scan> history,
  }) {
    final scores = {
      for (final e in exhibits)
        e.id: score(e, interests: interests, history: history),
    };
    final list = exhibits.toList();
    list.sort((a, b) {
      final byScore = scores[b.id]!.compareTo(scores[a.id]!);
      return byScore != 0 ? byScore : a.id.compareTo(b.id);
    });
    return list;
  }

  /// Εκθέματα που δεν έχει δει ο χρήστης, με σειρά συνάφειας.
  List<Exhibit> recommend(
    List<Exhibit> exhibits, {
    required Set<String> interests,
    required List<Scan> history,
  }) {
    final seen = {for (final s in history) s.exhibit.id};
    return _rank(
      exhibits.where((e) => !seen.contains(e.id)),
      interests: interests,
      history: history,
    );
  }

  /// Επιλέγει τα πιο συναφή εκθέματα που χωράνε στον χρόνο (παραμονή και περπάτημα)
  /// και τα βάζει σε σειρά κοντινότερου γείτονα από την είσοδο.
  /// Η αφετηρία [start] και η συνάρτηση [distance] ορίζουν τι σημαίνει "κοντά":
  /// η προεπιλογή είναι η ευθεία (αγνοεί τους ορόφους), στο μουσείο δίνεται ο [MuseumRouter].
  VisitPlan buildPlan(
    List<Exhibit> exhibits, {
    required int availableMinutes,
    required Set<String> interests,
    required List<Scan> history,
    DistanceFn distance = straightLine,
    Place start = defaultStart,
  }) {
    final ranked = _rank(exhibits, interests: interests, history: history);

    final chosen = <Exhibit>[];
    var visit = 0;
    for (final e in ranked) {
      if (visit + e.visitMinutes <= availableMinutes) {
        chosen.add(e);
        visit += e.visitMinutes;
      }
    }

    // Αν το περπάτημα ξεπερνά τον χρόνο, αφαιρούμε το λιγότερο συναφές έκθεμα.
    while (true) {
      final ordered = _route(chosen, distance, start);
      final meters = _walkMeters(ordered, distance, start);
      final walk = (meters / walkingMetersPerMinute).ceil();
      final visitSum = ordered.fold<int>(0, (sum, e) => sum + e.visitMinutes);
      if (visitSum + walk <= availableMinutes || ordered.length <= 1) {
        return VisitPlan(
          stops: ordered,
          visitMinutes: visitSum,
          walkMinutes: walk,
          walkMeters: meters,
        );
      }
      chosen.removeLast();
    }
  }

  /// Ευθεία απόσταση, η προεπιλογή όταν δεν δίνεται υπολογισμός διαδρομής.
  static double straightLine(Place a, Place b) =>
      math.sqrt(math.pow(b.x - a.x, 2) + math.pow(b.y - a.y, 2));

  List<Exhibit> _route(List<Exhibit> stops, DistanceFn distance, Place start) {
    final left = [...stops];
    final ordered = <Exhibit>[];
    var here = start;
    while (left.isNotEmpty) {
      // Μία φορά ανά βήμα η απόσταση προς κάθε υπόλοιπο έκθεμα (όχι μέσα στη sort).
      final from = here;
      final d = {for (final e in left) e.id: distance(from, e.place)};
      left.sort((a, b) {
        final byDistance = d[a.id]!.compareTo(d[b.id]!);
        return byDistance != 0 ? byDistance : a.id.compareTo(b.id);
      });
      final next = left.removeAt(0);
      ordered.add(next);
      here = next.place;
    }
    return ordered;
  }

  double _walkMeters(List<Exhibit> ordered, DistanceFn distance, Place start) {
    var meters = 0.0;
    var here = start;
    for (final e in ordered) {
      meters += distance(here, e.place);
      here = e.place;
    }
    return meters;
  }
}
