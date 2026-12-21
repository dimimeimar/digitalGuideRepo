import 'package:flutter/material.dart';

import '../../core/app_scope.dart';
import '../../data/models/exhibit.dart';

class ExhibitDetailScreen extends StatelessWidget {
  const ExhibitDetailScreen({super.key, required this.exhibit});

  final Exhibit exhibit;

  @override
  Widget build(BuildContext context) {
    final services = AppScope.of(context);
    final text = Theme.of(context).textTheme;
    final place = services.catalog.zoneName(exhibit.zoneId);
    final meta = [
      exhibit.creator,
      if (exhibit.period.isNotEmpty) exhibit.period,
      place,
    ].join(' · ');

    return Scaffold(
      appBar: AppBar(
        title: Text(exhibit.title),
        actions: [
          ListenableBuilder(
            listenable: services.activity,
            builder: (context, _) {
              final isFavorite =
                  services.activity.favoriteIds.contains(exhibit.id);
              return IconButton(
                tooltip: 'Αγαπημένο',
                icon: Icon(isFavorite ? Icons.favorite : Icons.favorite_border),
                onPressed: () => services.activity.toggleFavorite(exhibit.id),
              );
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const SizedBox(
            height: 200,
            child: Card(child: Icon(Icons.image_outlined, size: 64)),
          ),
          const SizedBox(height: 16),
          Text(exhibit.title, style: text.headlineSmall),
          const SizedBox(height: 4),
          Text(meta, style: text.bodySmall),
          const SizedBox(height: 16),
          Text(exhibit.description, style: text.bodyLarge),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            children: [for (final t in exhibit.tags) Chip(label: Text(t))],
          ),
        ],
      ),
    );
  }
}
