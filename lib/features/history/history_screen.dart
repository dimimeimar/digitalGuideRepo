import 'package:flutter/material.dart';

import '../../core/app_scope.dart';
import '../../core/ui.dart';
import '../exhibit/exhibit_tile.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final activity = AppScope.of(context).activity;
    return Scaffold(
      appBar: AppBar(title: const Text('Ιστορικό')),
      body: ListenableBuilder(
        listenable: activity,
        builder: (context, _) {
          final history = activity.history;
          if (history.isEmpty) {
            return const Center(child: Text('Το ιστορικό είναι άδειο.'));
          }
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: history.length,
            itemBuilder: (context, i) => ExhibitTile(
              exhibit: history[i].exhibit,
              subtitle: formatScan(history[i]),
            ),
          );
        },
      ),
    );
  }
}
