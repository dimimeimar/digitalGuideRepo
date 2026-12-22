import 'dart:math' as math;

import '../data/models/connector.dart';
import '../data/models/obstacle.dart';
import '../data/models/place.dart';
import '../data/models/zone.dart';
import 'pathfinder.dart';

/// Ένα τμήμα διαδρομής: περπάτημα μέσα σε έναν όροφο ή χρήση σκάλας/κυλιόμενης/ασανσέρ.
class RouteLeg {
  RouteLeg({
    required this.zoneId,
    required this.toZoneId,
    required this.points,
    required this.meters,
    this.connector,
  });

  /// Ο όροφος όπου ξεκινά το τμήμα και ο όροφος όπου καταλήγει.
  final String zoneId;
  final String toZoneId;

  /// Σημεία σε μέτρα. Για σύνδεση μεταξύ ορόφων: [αφετηρία, άφιξη].
  final List<math.Point<double>> points;

  /// Μέτρα περπατήματος. Για σύνδεση: τα ισοδύναμα μέτρα (extra_m) της σκάλας κ.λπ.
  final double meters;
  final Connector? connector;

  bool get isConnector => connector != null;

  /// Οι ενδιάμεσες κορυφές ενός περπατήματος είναι οι στροφές του.
  int get turns => isConnector ? 0 : math.max(0, points.length - 2);
}

class MuseumRoute {
  MuseumRoute(this.legs);

  final List<RouteLeg> legs;

  double get meters => legs.fold(0.0, (sum, l) => sum + l.meters);
  bool get changesFloor => legs.any((l) => l.isConnector);
}

class _Node {
  _Node(this.zoneId, this.x, this.y);

  final String zoneId;
  final double x;
  final double y;
}

class _Edge {
  _Edge(this.to, this.connector, this.reverse);

  final int to;
  final Connector connector;

  /// true όταν η αμφίδρομη σύνδεση διασχίζεται από το "to" προς το "from".
  final bool reverse;
}

class _Search {
  _Search(int n)
      : dist = List<double>.filled(n, double.infinity),
        prev = List<int>.filled(n, -1),
        via = List<_Edge?>.filled(n, null);

  final List<double> dist;
  final List<int> prev;
  final List<_Edge?> via;
}

/// Αποστάσεις και διαδρομές σε όλο το μουσείο, με πολλούς ορόφους.
///
/// Μέσα σε έναν όροφο δουλεύει ο [Pathfinder]. Οι όροφοι ενώνονται μέσω των άκρων των
/// συνδέσεων (σκάλες, κυλιόμενες, ασανσέρ), που είναι κόμβοι ενός μικρού γράφου.
/// Οι κυλιόμενες είναι μονής κατεύθυνσης.
///
/// Ένα πεδίο αποστάσεων (μία διέλευση πάνω στον όροφο) κρατιέται για κάθε σημείο
/// που χρησιμοποιήθηκε, γιατί το ίδιο σημείο ζητείται πολλές φορές από το πλάνο.
class MuseumRouter {
  MuseumRouter({
    required List<Zone> zones,
    required List<Obstacle> obstacles,
    required List<Connector> connectors,
  }) {
    for (final z in zones) {
      _zones[z.id] = z;
    }
    for (final o in obstacles) {
      (_obstacles[o.zoneId] ??= []).add(o);
    }
    for (final c in connectors) {
      final a = _node(c.fromZoneId, c.fromX, c.fromY);
      final b = _node(c.toZoneId, c.toX, c.toY);
      _edges[a].add(_Edge(b, c, false));
      if (c.bidirectional) _edges[b].add(_Edge(a, c, true));
    }
  }

  final Map<String, Zone> _zones = {};
  final Map<String, List<Obstacle>> _obstacles = {};
  final Map<String, Pathfinder> _finders = {};
  final Map<String, DistanceField?> _fields = {};
  final Map<String, _Search> _searches = {};
  final List<_Node> _nodes = [];
  final List<List<_Edge>> _edges = [];
  final Map<String, int> _nodeIndex = {};

  /// Πάνω από αυτό το πλήθος πεδίων το cache αδειάζει (κάθε πεδίο είναι ~200 KB).
  static const int _maxFields = 200;

  /// Ποινή (σε μέτρα) όταν δεν υπάρχει διαδρομή ανάμεσα σε δύο σημεία.
  static const double unreachablePenalty = 1000;

  int _node(String zoneId, double x, double y) {
    final key = '$zoneId|$x|$y';
    final existing = _nodeIndex[key];
    if (existing != null) return existing;
    _nodes.add(_Node(zoneId, x, y));
    _edges.add([]);
    return _nodeIndex[key] = _nodes.length - 1;
  }

  Pathfinder? _finderFor(String zoneId) {
    final cached = _finders[zoneId];
    if (cached != null) return cached;
    final zone = _zones[zoneId];
    if (zone == null) return null;
    return _finders[zoneId] = Pathfinder(
      width: zone.widthM,
      depth: zone.depthM,
      obstacles: _obstacles[zoneId] ?? const [],
    );
  }

  DistanceField? _fieldFor(String zoneId, double x, double y) {
    final key = '$zoneId|$x|$y';
    if (_fields.containsKey(key)) return _fields[key];
    if (_fields.length >= _maxFields) _fields.clear();
    final field = _finderFor(zoneId)?.distanceField(math.Point(x, y));
    _fields[key] = field;
    return field;
  }

  /// Κοντινότερες αποστάσεις από ένα σημείο προς όλους τους κόμβους συνδέσεων (Dijkstra).
  _Search _searchFrom(Place s) {
    final key = '${s.zoneId}|${s.x}|${s.y}';
    final cached = _searches[key];
    if (cached != null) return cached;

    final n = _nodes.length;
    final search = _Search(n);
    final done = List<bool>.filled(n, false);

    final first = _fieldFor(s.zoneId, s.x, s.y);
    if (first != null) {
      for (var i = 0; i < n; i++) {
        if (_nodes[i].zoneId == s.zoneId) {
          search.dist[i] = first.at(_nodes[i].x, _nodes[i].y);
        }
      }
    }

    while (true) {
      var u = -1;
      var best = double.infinity;
      for (var i = 0; i < n; i++) {
        if (!done[i] && search.dist[i] < best) {
          best = search.dist[i];
          u = i;
        }
      }
      if (u == -1) break;
      done[u] = true;

      for (final e in _edges[u]) {
        final d = search.dist[u] + e.connector.extraM;
        if (d < search.dist[e.to]) {
          search.dist[e.to] = d;
          search.prev[e.to] = u;
          search.via[e.to] = e;
        }
      }

      final node = _nodes[u];
      final field = _fieldFor(node.zoneId, node.x, node.y);
      if (field == null) continue;
      for (var m = 0; m < n; m++) {
        if (done[m] || m == u || _nodes[m].zoneId != node.zoneId) continue;
        final d = search.dist[u] + field.at(_nodes[m].x, _nodes[m].y);
        if (d < search.dist[m]) {
          search.dist[m] = d;
          search.prev[m] = u;
          search.via[m] = null;
        }
      }
    }
    return _searches[key] = search;
  }

  /// Ο κόμβος στον όροφο του στόχου από τον οποίο η συνολική διαδρομή είναι η συντομότερη.
  (int, double)? _bestEntry(_Search search, Place target) {
    var bestNode = -1;
    var best = double.infinity;
    for (var i = 0; i < _nodes.length; i++) {
      final node = _nodes[i];
      if (node.zoneId != target.zoneId || search.dist[i].isInfinite) continue;
      final field = _fieldFor(node.zoneId, node.x, node.y);
      if (field == null) continue;
      final total = search.dist[i] + field.at(target.x, target.y);
      if (total < best) {
        best = total;
        bestNode = i;
      }
    }
    return bestNode == -1 ? null : (bestNode, best);
  }

  /// Απόσταση σε μέτρα (πάνω στο πλέγμα, με τα ισοδύναμα μέτρα των συνδέσεων).
  /// Αν δεν υπάρχει διαδρομή, επιστρέφει ευθεία απόσταση με ποινή, ώστε το πλάνο να μη σπάει.
  double distance(Place a, Place b) {
    if (a.zoneId == b.zoneId) {
      final d = _fieldFor(a.zoneId, a.x, a.y)?.at(b.x, b.y) ?? double.infinity;
      if (d.isFinite) return d;
    } else {
      final entry = _bestEntry(_searchFrom(a), b);
      if (entry != null && entry.$2.isFinite) return entry.$2;
    }
    final dx = b.x - a.x;
    final dy = b.y - a.y;
    final straight = math.sqrt(dx * dx + dy * dy);
    return a.zoneId == b.zoneId ? straight : straight + unreachablePenalty;
  }

  RouteLeg? _walk(String zoneId, math.Point<double> from, math.Point<double> to) {
    final path = _finderFor(zoneId)?.findPath(from, to);
    if (path == null) return null;
    return RouteLeg(
      zoneId: zoneId,
      toZoneId: zoneId,
      points: path.points,
      meters: path.length,
    );
  }

  /// Η πλήρης διαδρομή, για να σχεδιαστεί στον χάρτη. Null αν δεν υπάρχει διαδρομή.
  MuseumRoute? route(Place a, Place b) {
    final from = math.Point(a.x, a.y);
    final to = math.Point(b.x, b.y);
    if (a.zoneId == b.zoneId) {
      final leg = _walk(a.zoneId, from, to);
      return leg == null ? null : MuseumRoute([leg]);
    }

    final search = _searchFrom(a);
    final entry = _bestEntry(search, b);
    if (entry == null) return null;

    final chain = <int>[];
    for (var i = entry.$1; i != -1; i = search.prev[i]) {
      chain.add(i);
    }
    final order = chain.reversed.toList();

    final legs = <RouteLeg>[];
    var zoneId = a.zoneId;
    var cursor = from;
    for (final k in order) {
      final node = _nodes[k];
      final edge = search.via[k];
      if (edge != null) {
        final c = edge.connector;
        final fromPoint = edge.reverse
            ? math.Point(c.toX, c.toY)
            : math.Point(c.fromX, c.fromY);
        final toPoint = math.Point(node.x, node.y);
        legs.add(RouteLeg(
          zoneId: zoneId,
          toZoneId: node.zoneId,
          points: [fromPoint, toPoint],
          meters: c.extraM,
          connector: c,
        ));
      } else {
        final leg = _walk(zoneId, cursor, math.Point(node.x, node.y));
        if (leg == null) return null;
        legs.add(leg);
      }
      zoneId = node.zoneId;
      cursor = math.Point(node.x, node.y);
    }
    final last = _walk(zoneId, cursor, to);
    if (last == null) return null;
    legs.add(last);
    return MuseumRoute([
      for (final l in legs)
        // Αφαιρούνται τα περπατήματα μηδενικού μήκους (π.χ. ασανσέρ στο ίδιο σημείο).
        if (l.isConnector || l.meters > 0.05) l,
    ]);
  }
}
