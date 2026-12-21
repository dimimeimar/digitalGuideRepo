import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/app_scope.dart';
import '../../data/models/exhibit.dart';
import '../../data/models/obstacle.dart';
import '../../data/models/zone.dart';
import '../../domain/pathfinder.dart';
import '../../domain/recommender.dart';
import '../exhibit/exhibit_detail_screen.dart';

/// Κάτοψη του χώρου με εκθέματα, εμπόδια, τη θέση του χρήστη και διαδρομή προς τον προορισμό.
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
  String? _targetId;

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
          final zone = catalog.zones.first;
          final exhibits = [
            for (final e in catalog.exhibits)
              if (e.zoneId == zone.id) e,
          ];
          final obstacles = [
            for (final o in catalog.obstacles)
              if (o.zoneId == zone.id) o,
          ];
          final history = services.activity.history;
          final userX = history.isEmpty
              ? Recommender.entranceX
              : history.first.exhibit.posX;
          final userY = history.isEmpty
              ? Recommender.entranceY
              : history.first.exhibit.posY;
          final target =
              _targetId == null ? null : catalog.exhibitById(_targetId!);

          RoutePath? route;
          if (target != null) {
            route = Pathfinder(
              width: zone.widthM,
              depth: zone.depthM,
              obstacles: obstacles,
            ).findPath(
              math.Point(userX, userY),
              math.Point(target.posX, target.posY),
            );
          }

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              AspectRatio(
                aspectRatio: zone.widthM / zone.depthM,
                child: CustomPaint(
                  painter: _MapPainter(
                    zone: zone,
                    exhibits: exhibits,
                    obstacles: obstacles,
                    route: route,
                    userX: userX,
                    userY: userY,
                    target: target,
                    scheme: Theme.of(context).colorScheme,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                history.isEmpty
                    ? 'Είστε στην είσοδο. Σαρώστε ένα έκθεμα για να ενημερωθεί η θέση σας.'
                    : 'Είστε κοντά στο: ${history.first.exhibit.title}',
              ),
              if (target != null) ...[
                const SizedBox(height: 8),
                _RouteInfo(
                  target: target,
                  route: route,
                  onOpen: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => ExhibitDetailScreen(exhibit: target),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 8),
              Text(
                'Πού θέλετε να πάτε;',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              RadioGroup<String>(
                groupValue: _targetId,
                onChanged: (v) => setState(() => _targetId = v),
                child: Column(
                  children: [
                    for (final e in exhibits)
                      RadioListTile<String>(
                        value: e.id,
                        title: Text(e.title),
                        subtitle: Text(e.isBooth ? 'Περίπτερο' : 'Έκθεμα'),
                      ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _RouteInfo extends StatelessWidget {
  const _RouteInfo({
    required this.target,
    required this.route,
    required this.onOpen,
  });

  final Exhibit target;
  final RoutePath? route;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final path = route;
    final String details;
    if (path == null) {
      details = 'Δεν βρέθηκε διαδρομή.';
    } else {
      final meters = path.length;
      final minutes = math.max(1, (meters / Recommender.walkingMetersPerMinute).ceil());
      // Τα ενδιάμεσα σημεία είναι οι στροφές της διαδρομής.
      final turns = math.max(0, path.points.length - 2);
      details = '${meters.round()} μ. · περίπου $minutes\' περπάτημα · $turns στροφές';
    }
    return Card(
      child: ListTile(
        leading: const Icon(Icons.navigation_outlined),
        title: Text(target.title),
        subtitle: Text(details),
        trailing: const Icon(Icons.chevron_right),
        onTap: onOpen,
      ),
    );
  }
}

class _MapPainter extends CustomPainter {
  _MapPainter({
    required this.zone,
    required this.exhibits,
    required this.obstacles,
    required this.route,
    required this.userX,
    required this.userY,
    required this.target,
    required this.scheme,
  });

  final Zone zone;
  final List<Exhibit> exhibits;
  final List<Obstacle> obstacles;
  final RoutePath? route;
  final double userX;
  final double userY;
  final Exhibit? target;
  final ColorScheme scheme;

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / zone.widthM;
    final sy = size.height / zone.depthM;
    Offset at(double x, double y) => Offset(x * sx, y * sy);

    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = scheme.surfaceContainerHighest,
    );
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = scheme.outline,
    );

    final wallPaint = Paint()..color = scheme.outline;
    for (final o in obstacles) {
      canvas.drawRect(
        Rect.fromLTWH(o.x * sx, o.y * sy, o.w * sx, o.h * sy),
        wallPaint,
      );
    }

    final path = route;
    if (path != null && path.points.length > 1) {
      final line = Path()
        ..moveTo(at(path.points.first.x, path.points.first.y).dx,
            at(path.points.first.x, path.points.first.y).dy);
      for (final p in path.points.skip(1)) {
        line.lineTo(at(p.x, p.y).dx, at(p.x, p.y).dy);
      }
      canvas.drawPath(
        line,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..strokeJoin = StrokeJoin.round
          ..strokeCap = StrokeCap.round
          ..color = scheme.tertiary,
      );
    }

    final goal = target;
    for (final e in exhibits) {
      final color = e.id == goal?.id
          ? scheme.tertiary
          : (e.isBooth ? scheme.secondary : scheme.primary);
      canvas.drawCircle(at(e.posX, e.posY), 7, Paint()..color = color);
    }

    final user = at(userX, userY);
    canvas.drawCircle(user, 11, Paint()..color = Colors.white);
    canvas.drawCircle(user, 8, Paint()..color = scheme.error);
  }

  @override
  bool shouldRepaint(_MapPainter old) =>
      old.userX != userX ||
      old.userY != userY ||
      old.target?.id != target?.id ||
      old.route != route ||
      old.obstacles != obstacles ||
      old.exhibits != exhibits ||
      old.scheme != scheme;
}
