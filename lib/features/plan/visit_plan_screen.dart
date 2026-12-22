import 'package:flutter/material.dart';

import '../../core/app_scope.dart';
import '../../data/models/place.dart';
import '../../data/models/visit_plan.dart';
import '../../data/repositories/catalog_repository.dart';
import '../../domain/recommender.dart';
import '../exhibit/exhibit_tile.dart';

class VisitPlanScreen extends StatefulWidget {
  const VisitPlanScreen({super.key});

  @override
  State<VisitPlanScreen> createState() => _VisitPlanScreenState();
}

class _VisitPlanScreenState extends State<VisitPlanScreen> {
  int _minutes = 40;
  final Map<String, Future<VisitPlan>> _plans = {};

  /// Το πλάνο υπολογίζεται με πραγματικές διαδρομές (πολλοί όροφοι), που στην πρώτη φορά
  /// παίρνει λίγο χρόνο. Γι' αυτό τρέχει μετά το πρώτο καρέ και η οθόνη δείχνει ένδειξη αναμονής.
  /// Το αποτέλεσμα κρατιέται ανά αίτημα, ώστε οι επόμενες αλλαγές να είναι άμεσες.
  Future<VisitPlan> _planFor(AppServices services) {
    final catalog = services.catalog;
    final activity = services.activity;
    final interests = {...activity.interests};
    final history = [...activity.history];
    final key = '$_minutes|${(interests.toList()..sort()).join(',')}|'
        '${history.length}|${catalog.exhibits.length}|${catalog.obstacles.length}';
    if (_plans.length > 24) _plans.clear();
    return _plans.putIfAbsent(
      key,
      () => Future<VisitPlan>.delayed(const Duration(milliseconds: 60), () {
        final entrance = catalog.entrance;
        final Place start;
        if (entrance != null) {
          start = Place(entrance.zoneId, entrance.posX, entrance.posY);
        } else if (catalog.zones.isNotEmpty) {
          start = Place(catalog.zones.first.id, 0, 0);
        } else {
          start = Recommender.defaultStart;
        }
        return services.recommender.buildPlan(
          catalog.exhibits,
          availableMinutes: _minutes,
          interests: interests,
          history: history,
          distance: services.router.distance,
          start: start,
        );
      }),
    );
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
          final planFuture = _planFor(services);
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
              FutureBuilder<VisitPlan>(
                future: planFuture,
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return const Text('Δεν υπολογίστηκε το πλάνο.');
                  }
                  final plan = snapshot.data;
                  if (plan == null) {
                    return const Padding(
                      padding: EdgeInsets.symmetric(vertical: 24),
                      child: Column(
                        children: [
                          CircularProgressIndicator(),
                          SizedBox(height: 12),
                          Text('Υπολογίζω τη διαδρομή στους ορόφους…'),
                        ],
                      ),
                    );
                  }
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        plan.isEmpty
                            ? 'Δεν χωράει κανένα έκθεμα σε αυτόν τον χρόνο.'
                            : 'Παραμονή ${plan.visitMinutes}\' + περπάτημα ${plan.walkMinutes}\' (περίπου ${plan.walkMeters.round()} μ.) = ${plan.totalMinutes}\'',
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
            ],
          );
        },
      ),
    );
  }
}
