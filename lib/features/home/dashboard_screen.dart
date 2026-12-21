import 'package:flutter/material.dart';

import '../../core/app_scope.dart';
import '../../core/ui.dart';
import '../exhibit/exhibit_tile.dart';
import '../history/history_screen.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final services = AppScope.of(context);
    final titles = Theme.of(context).textTheme.titleMedium;
    return Scaffold(
      appBar: AppBar(title: const Text('Ψηφιακός Ξεναγός')),
      body: ListenableBuilder(
        listenable: Listenable.merge([services.activity, services.catalog]),
        builder: (context, _) {
          final history = services.activity.history;
          final recent = history.take(3).toList();
          final suggestions = services.recommender.recommend(
            services.catalog.exhibits,
            interests: services.activity.interests,
            history: history,
          );
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text('Είδατε πρόσφατα', style: titles),
              if (recent.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: Text('Δεν έχετε σαρώσει ακόμη κάποιο έκθεμα.'),
                ),
              for (final s in recent)
                ExhibitTile(exhibit: s.exhibit, subtitle: formatScan(s)),
              TextButton(
                onPressed: () => openScreen(context, const HistoryScreen()),
                child: const Text('Όλο το ιστορικό'),
              ),
              const SizedBox(height: 16),
              Text('Ίσως σας αρέσουν', style: titles),
              for (final e in suggestions) ExhibitTile(exhibit: e),
            ],
          );
        },
      ),
    );
  }
}
