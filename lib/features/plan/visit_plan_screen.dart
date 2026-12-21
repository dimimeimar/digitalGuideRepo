import 'package:flutter/material.dart';

import '../../core/app_scope.dart';
import '../../data/repositories/catalog_repository.dart';
import '../../domain/recommender.dart';
import '../../domain/route_distances.dart';
import '../exhibit/exhibit_tile.dart';

class VisitPlanScreen extends StatefulWidget {
  const VisitPlanScreen({super.key});

  @override
  State<VisitPlanScreen> createState() => _VisitPlanScreenState();
}

class _VisitPlanScreenState extends State<VisitPlanScreen> {
  int _minutes = 40;
  RouteDistances? _routes;
  String? _routesKey;

  /// Αποστάσεις διαδρομής για την πρώτη ζώνη. Ξαναφτιάχνονται μόνο αν αλλάξει ο κατάλογος.
  RouteDistances? _routeDistances(CatalogRepository catalog) {
    if (catalog.zones.isEmpty) return null;
    final zone = catalog.zones.first;
    final obstacles = [
      for (final o in catalog.obstacles)
        if (o.zoneId == zone.id) o,
    ];
    final key = '${zone.id}|${obstacles.length}';
    if (_routes == null || _routesKey != key) {
      _routes = RouteDistances(zone: zone, obstacles: obstacles);
      _routesKey = key;
    }
    return _routes;
  }

  @override
  Widget build(BuildContext context) {
    final services = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Πλάνο επίσκεψης')),
      body: ListenableBuilder(
        listenable: Listenable.merge([services.activity, services.catalog]),
        builder: (context, _) {
          final catalog = services.catalog;
          final activity = services.activity;
          final tags = {for (final e in catalog.exhibits) ...e.tags}.toList()
            ..sort();
          final plan = services.recommender.buildPlan(
            catalog.exhibits,
            availableMinutes: _minutes,
            interests: activity.interests,
            history: activity.history,
            distance: _routeDistances(catalog)?.between ?? Recommender.straightLine,
          );
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const Text('Διαθέσιμος χρόνος'),
              const SizedBox(height: 8),
              SegmentedButton<int>(
                segments: const [
                  ButtonSegment(value: 20, label: Text("20'")),
                  ButtonSegment(value: 40, label: Text("40'")),
                  ButtonSegment(value: 60, label: Text("60'")),
                ],
                selected: {_minutes},
                onSelectionChanged: (s) => setState(() => _minutes = s.first),
              ),
              const SizedBox(height: 16),
              const Text('Ενδιαφέροντα'),
              Wrap(
                spacing: 8,
                children: [
                  for (final tag in tags)
                    FilterChip(
                      label: Text(tag),
                      selected: activity.interests.contains(tag),
                      onSelected: (_) => activity.toggleInterest(tag),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                plan.isEmpty
                    ? 'Δεν χωράει κανένα έκθεμα σε αυτόν τον χρόνο.'
                    : 'Παραμονή ${plan.visitMinutes}\' + περπάτημα ${plan.walkMinutes}\' (${plan.walkMeters.round()} μ.) = ${plan.totalMinutes}\'',
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: 8),
              for (var i = 0; i < plan.stops.length; i++)
                ExhibitTile(
                  exhibit: plan.stops[i],
                  subtitle:
                      '${i + 1}. ${catalog.zoneName(plan.stops[i].zoneId)} · ${plan.stops[i].visitMinutes} λεπτά',
                ),
            ],
          );
        },
      ),
    );
  }
}
