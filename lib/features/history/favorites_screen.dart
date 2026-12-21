import 'package:flutter/material.dart';

import '../../core/app_scope.dart';
import '../exhibit/exhibit_tile.dart';

class FavoritesScreen extends StatelessWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final services = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Αγαπημένα')),
      body: ListenableBuilder(
        listenable: Listenable.merge([services.activity, services.catalog]),
        builder: (context, _) {
          final favorites = [
            for (final e in services.catalog.exhibits)
              if (services.activity.favoriteIds.contains(e.id)) e,
          ];
          if (favorites.isEmpty) {
            return const Center(child: Text('Δεν έχετε αγαπημένα ακόμη.'));
          }
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [for (final e in favorites) ExhibitTile(exhibit: e)],
          );
        },
      ),
    );
  }
}
