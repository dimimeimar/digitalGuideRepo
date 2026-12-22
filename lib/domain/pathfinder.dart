import 'dart:math' as math;
import 'dart:typed_data';

import '../data/models/obstacle.dart';

/// Διαδρομή ως σειρά σημείων σε μέτρα.
class RoutePath {
  const RoutePath(this.points);

  final List<math.Point<double>> points;

  double get length {
    var total = 0.0;
    for (var i = 1; i < points.length; i++) {
      total += points[i - 1].distanceTo(points[i]);
    }
    return total;
  }
}

/// Βρίσκει διαδρομή γύρω από εμπόδια με A* σε πλέγμα.
///
/// Το πλέγμα φτιάχνεται μία φορά από τα εμπόδια (με περιθώριο [clearance] γύρω τους).
/// Ο A* κρατά τα ανοιχτά κελιά σε δυαδικό σωρό (min-heap) με τεμπέλικη διαγραφή:
/// όταν βρεθεί καλύτερο κόστος, μπαίνει νέα εγγραφή και οι παλιές αγνοούνται.
class Pathfinder {
  Pathfinder({
    required double width,
    required double depth,
    required List<Obstacle> obstacles,
    this.cell = 0.5,
    double clearance = 0.2,
  })  : cols = (width / cell).ceil(),
        rows = (depth / cell).ceil() {
    _blocked = List<bool>.filled(cols * rows, false);
    // Για κάθε εμπόδιο μαρκάρονται μόνο τα κελιά που καλύπτει (όχι όλα τα κελιά × όλα τα εμπόδια):
    // το μουσείο έχει πάνω από χίλια εμπόδια σε πλέγμα δεκάδων χιλιάδων κελιών.
    // Ένα κελί μπλοκάρεται όταν το κέντρο του πέφτει μέσα στο εμπόδιο και το περιθώριο.
    for (final o in obstacles) {
      final c0 = math.max(0, ((o.x - clearance) / cell - 0.5).ceil());
      final c1 = math.min(cols - 1, ((o.x + o.w + clearance) / cell - 0.5).floor());
      final r0 = math.max(0, ((o.y - clearance) / cell - 0.5).ceil());
      final r1 = math.min(rows - 1, ((o.y + o.h + clearance) / cell - 0.5).floor());
      for (var r = r0; r <= r1; r++) {
        for (var c = c0; c <= c1; c++) {
          _blocked[r * cols + c] = true;
        }
      }
    }
  }

  final double cell;
  final int cols;
  final int rows;
  late final List<bool> _blocked;

  static const double _diagonal = math.sqrt2;

  bool _free(int c, int r) =>
      c >= 0 && r >= 0 && c < cols && r < rows && !_blocked[r * cols + c];

  int _col(double x) => (x / cell).floor().clamp(0, cols - 1).toInt();
  int _row(double y) => (y / cell).floor().clamp(0, rows - 1).toInt();

  math.Point<double> _center(int index) => math.Point(
        ((index % cols) + 0.5) * cell,
        ((index ~/ cols) + 0.5) * cell,
      );

  bool _blockedAt(double x, double y) => !_free(_col(x), _row(y));

  /// Το κοντινότερο ελεύθερο κελί (ο χρήστης ή ο στόχος μπορεί να είναι μέσα σε εμπόδιο).
  int? _nearestFree(int c0, int r0) {
    if (_free(c0, r0)) return r0 * cols + c0;
    final maxRing = math.max(cols, rows);
    for (var ring = 1; ring <= maxRing; ring++) {
      int? best;
      var bestDistance = double.infinity;
      for (var dr = -ring; dr <= ring; dr++) {
        for (var dc = -ring; dc <= ring; dc++) {
          if (math.max(dc.abs(), dr.abs()) != ring) continue;
          if (!_free(c0 + dc, r0 + dr)) continue;
          final distance = (dc * dc + dr * dr).toDouble();
          if (distance < bestDistance) {
            bestDistance = distance;
            best = (r0 + dr) * cols + (c0 + dc);
          }
        }
      }
      if (best != null) return best;
    }
    return null;
  }

  /// Επιστρέφει null όταν δεν υπάρχει διαδρομή.
  RoutePath? findPath(math.Point<double> start, math.Point<double> goal) {
    final s = _nearestFree(_col(start.x), _row(start.y));
    final g = _nearestFree(_col(goal.x), _row(goal.y));
    if (s == null || g == null) return null;
    if (s == g) return RoutePath([start, goal]);

    final cells = _search(s, g);
    if (cells == null) return null;
    final centers = [for (final i in cells) _center(i)];
    // Η εξομάλυνση γίνεται με την πραγματική αφετηρία και τον πραγματικό στόχο στα άκρα
    // (όχι με τα κέντρα των κελιών τους), ώστε μια ελεύθερη ευθεία να μένει ευθεία.
    return RoutePath(_smooth([start, ...centers, goal]));
  }

  /// Αποστάσεις από ένα σημείο προς όλο τον όροφο με μία διέλευση (Dijkstra).
  /// Ένα πεδίο δίνει την απόσταση προς οποιοδήποτε σημείο, ενώ ο [findPath] ένα ζεύγος τη φορά.
  /// Οι αποστάσεις είναι πάνω στο πλέγμα (λίγο μεγαλύτερες από την πραγματική διαδρομή, έως ~8%).
  DistanceField? distanceField(math.Point<double> start) {
    final s = _nearestFree(_col(start.x), _row(start.y));
    if (s == null) return null;
    final n = cols * rows;
    final cost = Float32List(n)..fillRange(0, n, double.infinity);
    final closed = Uint8List(n);
    final diagonalStep = cell * _diagonal;
    cost[s] = 0;
    final open = _MinHeap()..push(0, s);
    while (open.isNotEmpty) {
      final current = open.pop();
      if (closed[current] == 1) continue;
      closed[current] = 1;
      final c = current % cols;
      final r = current ~/ cols;
      final base = cost[current];
      for (var dr = -1; dr <= 1; dr++) {
        for (var dc = -1; dc <= 1; dc++) {
          if (dc == 0 && dr == 0) continue;
          if (!_free(c + dc, r + dr)) continue;
          final diagonal = dc != 0 && dr != 0;
          if (diagonal && (!_free(c + dc, r) || !_free(c, r + dr))) continue;
          final next = (r + dr) * cols + (c + dc);
          if (closed[next] == 1) continue;
          final candidate = base + (diagonal ? diagonalStep : cell);
          if (candidate < cost[next]) {
            cost[next] = candidate;
            open.push(candidate, next);
          }
        }
      }
    }
    return DistanceField._(this, cost, start.distanceTo(_center(s)));
  }

  List<int>? _search(int start, int goal) {
    final n = cols * rows;
    final cost = List<double>.filled(n, double.infinity);
    final parent = List<int>.filled(n, -1);
    final closed = List<bool>.filled(n, false);
    cost[start] = 0;

    double heuristic(int i) {
      final dx = ((i % cols) - (goal % cols)).abs();
      final dy = ((i ~/ cols) - (goal ~/ cols)).abs();
      return (dx + dy) + (_diagonal - 2) * math.min(dx, dy);
    }

    final open = _MinHeap()..push(heuristic(start), start);
    while (open.isNotEmpty) {
      final current = open.pop();
      if (closed[current]) continue; // παλιότερη, χειρότερη εγγραφή

      if (current == goal) {
        final path = <int>[];
        for (var i = goal; i != -1; i = parent[i]) {
          path.add(i);
        }
        return path.reversed.toList();
      }

      closed[current] = true;
      final c = current % cols;
      final r = current ~/ cols;
      for (var dr = -1; dr <= 1; dr++) {
        for (var dc = -1; dc <= 1; dc++) {
          if (dc == 0 && dr == 0) continue;
          if (!_free(c + dc, r + dr)) continue;
          final diagonal = dc != 0 && dr != 0;
          // Όχι κόψιμο γωνίας: και τα δύο γειτονικά κελιά πρέπει να είναι ελεύθερα.
          if (diagonal && (!_free(c + dc, r) || !_free(c, r + dr))) continue;
          final next = (r + dr) * cols + (c + dc);
          if (closed[next]) continue;
          final candidate = cost[current] + (diagonal ? _diagonal : 1.0);
          if (candidate < cost[next]) {
            cost[next] = candidate;
            parent[next] = current;
            open.push(candidate + heuristic(next), next);
          }
        }
      }
    }
    return null;
  }

  /// Αφαιρεί ενδιάμεσα σημεία όταν η ευθεία ανάμεσα σε δύο σημεία είναι ελεύθερη.
  List<math.Point<double>> _smooth(List<math.Point<double>> points) {
    if (points.length <= 2) return points;
    final result = <math.Point<double>>[points.first];
    var i = 0;
    while (i < points.length - 1) {
      var j = points.length - 1;
      while (j > i + 1 && !_lineClear(points[i], points[j])) {
        j--;
      }
      result.add(points[j]);
      i = j;
    }
    return result;
  }

  bool _lineClear(math.Point<double> a, math.Point<double> b) {
    final steps = (a.distanceTo(b) / (cell / 2)).ceil();
    for (var k = 1; k < steps; k++) {
      final t = k / steps;
      final x = a.x + (b.x - a.x) * t;
      final y = a.y + (b.y - a.y) * t;
      if (_blockedAt(x, y)) return false;
    }
    return true;
  }
}

/// Αποστάσεις από ένα σημείο προς όλα τα κελιά ενός ορόφου. Φτιάχνεται από το [Pathfinder.distanceField].
class DistanceField {
  DistanceField._(this._finder, this._cost, this._startOffset);

  final Pathfinder _finder;
  final Float32List _cost;
  final double _startOffset;

  /// Απόσταση σε μέτρα προς το (x, y), ή άπειρο αν δεν υπάρχει διαδρομή.
  double at(double x, double y) {
    final i = _finder._nearestFree(_finder._col(x), _finder._row(y));
    if (i == null) return double.infinity;
    final c = _cost[i];
    if (c.isInfinite) return double.infinity;
    return _startOffset + c + _finder._center(i).distanceTo(math.Point(x, y));
  }
}

/// Δυαδικός σωρός ελαχίστου με κλειδί τον αριθμό f και τιμή το δείκτη κελιού.
class _MinHeap {
  final List<double> _keys = [];
  final List<int> _values = [];

  bool get isNotEmpty => _values.isNotEmpty;

  void push(double key, int value) {
    _keys.add(key);
    _values.add(value);
    var i = _values.length - 1;
    while (i > 0) {
      final parent = (i - 1) ~/ 2;
      if (_keys[parent] <= _keys[i]) break;
      _swap(i, parent);
      i = parent;
    }
  }

  /// Αφαιρεί και επιστρέφει την τιμή με το μικρότερο κλειδί.
  int pop() {
    final top = _values.first;
    final lastKey = _keys.removeLast();
    final lastValue = _values.removeLast();
    if (_values.isNotEmpty) {
      _keys[0] = lastKey;
      _values[0] = lastValue;
      var i = 0;
      while (true) {
        final left = 2 * i + 1;
        final right = left + 1;
        var smallest = i;
        if (left < _values.length && _keys[left] < _keys[smallest]) {
          smallest = left;
        }
        if (right < _values.length && _keys[right] < _keys[smallest]) {
          smallest = right;
        }
        if (smallest == i) break;
        _swap(i, smallest);
        i = smallest;
      }
    }
    return top;
  }

  void _swap(int a, int b) {
    final k = _keys[a];
    _keys[a] = _keys[b];
    _keys[b] = k;
    final v = _values[a];
    _values[a] = _values[b];
    _values[b] = v;
  }
}
