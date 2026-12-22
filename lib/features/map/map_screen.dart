import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/app_scope.dart';
import '../../data/models/connector.dart';
import '../../data/models/exhibit.dart';
import '../../data/models/facility.dart';
import '../../data/models/obstacle.dart';
import '../../data/models/place.dart';
import '../../data/models/zone.dart';
import '../../data/repositories/catalog_repository.dart';
import '../../domain/museum_router.dart';
import '../../domain/recommender.dart';
import '../exhibit/exhibit_detail_screen.dart';

/// Προορισμός πλοήγησης: έκθεμα ή παροχή (WC, καφέ, ...).
class _Target {
  const _Target({
    required this.title,
    required this.subtitle,
    required this.place,
    this.exhibit,
  });

  final String title;
  final String subtitle;
  final Place place;
  final Exhibit? exhibit;
}

/// Κάτοψη του μουσείου ανά όροφο, με εκθέματα, παροχές, σκάλες/ασανσέρ, τη θέση του χρήστη
/// και διαδρομή προς τον προορισμό (και ανάμεσα σε ορόφους).
///
/// Θέση χρήστη (προσωρινά): το τελευταίο έκθεμα που σάρωσε, αλλιώς η είσοδος.
/// Αυτή είναι η λογική των "σημείων αναφοράς": μια σάρωση σε γνωστή θέση δίνει θέση.
/// Επόμενο βήμα: βέλος κατεύθυνσης με πυξίδα.
class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  String? _zoneId; // ο όροφος που φαίνεται· null = ο όροφος του χρήστη
  _Target? _target;
  String _query = '';
  bool _showExhibits = false;
  final Map<String, Future<MuseumRoute?>> _routes = {};

  Future<MuseumRoute?> _routeFor(AppServices services, Place from, Place to) {
    final key = '$from>$to|${services.catalog.obstacles.length}';
    if (_routes.length > 8) _routes.clear();
    return _routes.putIfAbsent(
      key,
      () => Future<MuseumRoute?>.delayed(
        const Duration(milliseconds: 60),
        () => services.router.route(from, to),
      ),
    );
  }

  Place _userPlace(AppServices services) {
    final history = services.activity.history;
    if (history.isNotEmpty) return history.first.exhibit.place;
    final entrance = services.catalog.entrance;
    if (entrance != null) {
      return Place(entrance.zoneId, entrance.posX, entrance.posY);
    }
    return Place(services.catalog.zones.first.id, 0, 0);
  }

  List<_Target> _targets(CatalogRepository catalog, String shownZoneId) {
    final q = _query.trim().toLowerCase();
    bool matches(String a, String b) =>
        q.isEmpty || a.toLowerCase().contains(q) || b.toLowerCase().contains(q);
    if (!_showExhibits) {
      return [
        for (final f in catalog.facilities)
          if (matches(f.name, f.nameEn))
            _Target(
              title: f.name,
              subtitle: catalog.zoneName(f.zoneId),
              place: Place(f.zoneId, f.posX, f.posY),
            ),
      ];
    }
    final list = [
      for (final e in catalog.exhibits)
        if (matches(e.title, e.titleEn))
          _Target(
            title: e.title,
            subtitle: '${catalog.zoneName(e.zoneId)} · ${e.room}',
            place: e.place,
            exhibit: e,
          ),
    ];
    // Πρώτα τα εκθέματα του ορόφου που βλέπει ο χρήστης.
    list.sort((a, b) {
      final aHere = a.place.zoneId == shownZoneId ? 0 : 1;
      final bHere = b.place.zoneId == shownZoneId ? 0 : 1;
      final byFloor = aHere.compareTo(bHere);
      return byFloor != 0 ? byFloor : a.title.compareTo(b.title);
    });
    return list.take(50).toList();
  }

  @override
  Widget build(BuildContext context) {
    final services = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Χάρτης')),
      body: ListenableBuilder(
        listenable: Listenable.merge([services.activity, services.catalog]),
        builder: (context, _) {
          final catalog = services.catalog;
          if (catalog.zones.isEmpty) {
            return const Center(child: Text('Δεν υπάρχει διαθέσιμος χάρτης.'));
          }
          final zones = [...catalog.zones]
            ..sort((a, b) => b.level.compareTo(a.level));
          final user = _userPlace(services);
          final shown = zones.firstWhere(
            (z) => z.id == (_zoneId ?? user.zoneId),
            orElse: () => zones.first,
          );
          final target = _target;
          final routeFuture =
              target == null ? null : _routeFor(services, user, target.place);

          return FutureBuilder<MuseumRoute?>(
            future: routeFuture,
            builder: (context, snapshot) {
              final waiting =
                  routeFuture != null && snapshot.connectionState != ConnectionState.done;
              final route = snapshot.data;
              return Column(
                children: [
                  _FloorChips(
                    zones: zones,
                    selectedId: shown.id,
                    userZoneId: user.zoneId,
                    onSelected: (id) => setState(() => _zoneId = id),
                  ),
                  _MapView(
                    zone: shown,
                    obstacles: [
                      for (final o in catalog.obstacles)
                        if (o.zoneId == shown.id) o,
                    ],
                    exhibits: [
                      for (final e in catalog.exhibits)
                        if (e.zoneId == shown.id) e,
                    ],
                    facilities: [
                      for (final f in catalog.facilities)
                        if (f.zoneId == shown.id) f,
                    ],
                    connectors: catalog.connectors,
                    route: route,
                    user: user.zoneId == shown.id ? user : null,
                    target: target != null && target.place.zoneId == shown.id
                        ? target.place
                        : null,
                  ),
                  if (target != null)
                    _RouteInfo(
                      target: target,
                      route: route,
                      waiting: waiting,
                      catalog: catalog,
                      onShowFloor: (id) => setState(() => _zoneId = id),
                      onClear: () => setState(() {
                        _target = null;
                        _zoneId = null;
                      }),
                      onOpen: target.exhibit == null
                          ? null
                          : () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) =>
                                      ExhibitDetailScreen(exhibit: target.exhibit!),
                                ),
                              ),
                    ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            decoration: const InputDecoration(
                              prefixIcon: Icon(Icons.search),
                              hintText: 'Πού θέλετε να πάτε;',
                              isDense: true,
                            ),
                            onChanged: (v) => setState(() => _query = v),
                          ),
                        ),
                        const SizedBox(width: 8),
                        ChoiceChip(
                          label: const Text('Παροχές'),
                          selected: !_showExhibits,
                          onSelected: (_) => setState(() => _showExhibits = false),
                        ),
                        const SizedBox(width: 4),
                        ChoiceChip(
                          label: const Text('Εκθέματα'),
                          selected: _showExhibits,
                          onSelected: (_) => setState(() => _showExhibits = true),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: ListView(
                      children: [
                        for (final t in _targets(catalog, shown.id))
                          ListTile(
                            dense: true,
                            leading: Icon(
                              t.exhibit == null
                                  ? Icons.place_outlined
                                  : Icons.museum_outlined,
                            ),
                            title: Text(t.title),
                            subtitle: Text(t.subtitle),
                            onTap: () => setState(() {
                              _target = t;
                              _zoneId = null;
                            }),
                          ),
                      ],
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

class _FloorChips extends StatelessWidget {
  const _FloorChips({
    required this.zones,
    required this.selectedId,
    required this.userZoneId,
    required this.onSelected,
  });

  final List<Zone> zones;
  final String selectedId;
  final String userZoneId;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Row(
        children: [
          for (final z in zones)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                avatar: z.id == userZoneId
                    ? const Icon(Icons.my_location, size: 16)
                    : null,
                label: Text(z.name),
                selected: z.id == selectedId,
                onSelected: (_) => onSelected(z.id),
              ),
            ),
        ],
      ),
    );
  }
}

class _MapView extends StatelessWidget {
  const _MapView({
    required this.zone,
    required this.obstacles,
    required this.exhibits,
    required this.facilities,
    required this.connectors,
    required this.route,
    required this.user,
    required this.target,
  });

  final Zone zone;
  final List<Obstacle> obstacles;
  final List<Exhibit> exhibits;
  final List<Facility> facilities;
  final List<Connector> connectors;
  final MuseumRoute? route;
  final Place? user;
  final Place? target;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final height = width * zone.depthM / zone.widthM;
        // Pinch για μεγέθυνση και σύρσιμο, ώστε να φαίνονται τα μικρά εκθέματα.
        return ClipRect(
          child: SizedBox(
            width: width,
            height: math.min(height, 340),
            child: InteractiveViewer(
              minScale: 1,
              maxScale: 8,
              child: Center(
                child: SizedBox(
                  width: width,
                  height: height,
                  child: CustomPaint(
                    painter: _MapPainter(
                      zone: zone,
                      obstacles: obstacles,
                      exhibits: exhibits,
                      facilities: facilities,
                      connectors: connectors,
                      route: route,
                      user: user,
                      target: target,
                      scheme: scheme,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _RouteInfo extends StatelessWidget {
  const _RouteInfo({
    required this.target,
    required this.route,
    required this.waiting,
    required this.catalog,
    required this.onShowFloor,
    required this.onClear,
    required this.onOpen,
  });

  final _Target target;
  final MuseumRoute? route;
  final bool waiting;
  final CatalogRepository catalog;
  final ValueChanged<String> onShowFloor;
  final VoidCallback onClear;
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    final r = route;
    final String details;
    if (waiting) {
      details = 'Υπολογίζω τη διαδρομή…';
    } else if (r == null) {
      details = 'Δεν βρέθηκε διαδρομή.';
    } else {
      final meters = r.meters;
      final minutes =
          math.max(1, (meters / Recommender.walkingMetersPerMinute).ceil());
      details = 'περίπου ${meters.round()} μ. · $minutes\' περπάτημα';
    }
    return Card(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 0),
      child: Column(
        children: [
          ListTile(
            dense: true,
            leading: const Icon(Icons.navigation_outlined),
            title: Text(target.title),
            subtitle: Text(details),
            trailing: IconButton(
              icon: const Icon(Icons.close),
              tooltip: 'Άκυρο',
              onPressed: onClear,
            ),
            onTap: onOpen,
          ),
          if (r != null)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
              child: Row(
                children: [
                  for (final leg in r.legs)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ActionChip(
                        avatar: Icon(
                          leg.isConnector
                              ? Icons.stairs_outlined
                              : Icons.directions_walk,
                          size: 16,
                        ),
                        label: Text(
                          leg.isConnector
                              ? '${leg.connector!.kindLabel} → ${catalog.zoneName(leg.toZoneId)}'
                              : '${catalog.zoneName(leg.zoneId)} ${leg.meters.round()} μ.',
                        ),
                        onPressed: () => onShowFloor(leg.zoneId),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _MapPainter extends CustomPainter {
  _MapPainter({
    required this.zone,
    required this.obstacles,
    required this.exhibits,
    required this.facilities,
    required this.connectors,
    required this.route,
    required this.user,
    required this.target,
    required this.scheme,
  });

  final Zone zone;
  final List<Obstacle> obstacles;
  final List<Exhibit> exhibits;
  final List<Facility> facilities;
  final List<Connector> connectors;
  final MuseumRoute? route;
  final Place? user;
  final Place? target;
  final ColorScheme scheme;

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / zone.widthM;
    final sy = size.height / zone.depthM;
    Offset at(double x, double y) => Offset(x * sx, y * sy);

    // Δάπεδο παντού, μετά τα κενά (εκεί που δεν υπάρχει δάπεδο) και οι τοίχοι/έπιπλα.
    canvas.drawRect(Offset.zero & size, Paint()..color = scheme.surface);
    final voidPath = Path();
    final solidPath = Path();
    for (final o in obstacles) {
      final rect = Rect.fromLTWH(o.x * sx, o.y * sy, o.w * sx, o.h * sy);
      (o.label == 'void' ? voidPath : solidPath).addRect(rect);
    }
    canvas.drawPath(voidPath, Paint()..color = scheme.surfaceContainerHighest);
    canvas.drawPath(solidPath, Paint()..color = scheme.outline);

    // Σκάλες, κυλιόμενες, ασανσέρ που ξεκινούν ή τελειώνουν σε αυτόν τον όροφο.
    final connectorPaint = Paint()..color = scheme.tertiary;
    for (final c in connectors) {
      if (c.fromZoneId == zone.id) _diamond(canvas, at(c.fromX, c.fromY), connectorPaint);
      if (c.toZoneId == zone.id) _diamond(canvas, at(c.toX, c.toY), connectorPaint);
    }

    for (final f in facilities) {
      final p = at(f.posX, f.posY);
      canvas.drawRect(
        Rect.fromCenter(center: p, width: 7, height: 7),
        Paint()..color = f.isEntrance ? Colors.green : scheme.secondary,
      );
    }

    for (final e in exhibits) {
      canvas.drawCircle(
        at(e.posX, e.posY),
        2.5,
        Paint()..color = e.isBooth ? scheme.secondary : scheme.primary,
      );
    }

    final r = route;
    if (r != null) {
      final linePaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round
        ..color = Colors.deepOrange;
      for (final leg in r.legs) {
        if (leg.zoneId != zone.id || leg.points.length < 2) continue;
        final line = Path()
          ..moveTo(at(leg.points.first.x, leg.points.first.y).dx,
              at(leg.points.first.x, leg.points.first.y).dy);
        for (final p in leg.points.skip(1)) {
          line.lineTo(at(p.x, p.y).dx, at(p.x, p.y).dy);
        }
        canvas.drawPath(line, linePaint);
      }
    }

    final goal = target;
    if (goal != null) {
      canvas.drawCircle(
        at(goal.x, goal.y),
        8,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = Colors.deepOrange,
      );
    }

    final me = user;
    if (me != null) {
      final p = at(me.x, me.y);
      canvas.drawCircle(p, 8, Paint()..color = Colors.white);
      canvas.drawCircle(p, 5.5, Paint()..color = scheme.error);
    }
  }

  void _diamond(Canvas canvas, Offset c, Paint paint) {
    const r = 5.0;
    canvas.drawPath(
      Path()
        ..moveTo(c.dx, c.dy - r)
        ..lineTo(c.dx + r, c.dy)
        ..lineTo(c.dx, c.dy + r)
        ..lineTo(c.dx - r, c.dy)
        ..close(),
      paint,
    );
  }

  @override
  bool shouldRepaint(_MapPainter old) =>
      old.zone.id != zone.id ||
      old.user != user ||
      old.target != target ||
      old.route != route ||
      old.obstacles.length != obstacles.length ||
      old.exhibits.length != exhibits.length ||
      old.scheme != scheme;
}
