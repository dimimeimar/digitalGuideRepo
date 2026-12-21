import 'package:flutter/material.dart';

import '../../core/ui.dart';
import '../../data/models/exhibit.dart';
import 'exhibit_detail_screen.dart';

class ExhibitTile extends StatelessWidget {
  const ExhibitTile({super.key, required this.exhibit, this.subtitle});

  final Exhibit exhibit;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: Icon(exhibit.isBooth ? Icons.storefront_outlined : Icons.museum_outlined),
        title: Text(exhibit.title),
        subtitle: Text(subtitle ?? exhibit.creator),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => openScreen(context, ExhibitDetailScreen(exhibit: exhibit)),
      ),
    );
  }
}
