import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../core/app_scope.dart';
import '../../core/ui.dart';
import '../../data/models/exhibit.dart';
import '../exhibit/exhibit_detail_screen.dart';

/// Εδώ θα μπει η κάμερα και η αναγνώριση με το μοντέλο.
/// Προς το παρόν η αναγνώριση προσομοιώνεται με κουμπί, αλλά η ροή είναι η τελική:
/// RecognitionService -> κατάλογος -> ιστορικό -> πληροφορίες πάνω από την εικόνα.
class ScanScreen extends StatefulWidget {
  const ScanScreen({super.key});

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  Exhibit? _detected;
  double _confidence = 0;

  Future<void> _simulate() async {
    final services = AppScope.of(context);
    final result = await services.recognition.recognise(Uint8List(0));
    if (result == null) return;
    final exhibit = services.catalog.exhibitById(result.exhibitId);
    if (exhibit == null) return;
    await services.activity.recordScan(exhibit, confidence: result.confidence);
    if (!mounted) return;
    setState(() {
      _detected = exhibit;
      _confidence = result.confidence;
    });
  }

  @override
  Widget build(BuildContext context) {
    final detected = _detected;
    return Scaffold(
      appBar: AppBar(title: const Text('Σάρωση')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Expanded(
              child: Container(
                width: double.infinity,
                color: Colors.black87,
                child: Stack(
                  children: [
                    const Center(
                      child: Text(
                        'Εδώ θα εμφανίζεται η κάμερα',
                        style: TextStyle(color: Colors.white70),
                      ),
                    ),
                    if (detected != null)
                      Positioned(
                        left: 12,
                        right: 12,
                        bottom: 12,
                        child: _Overlay(
                          exhibit: detected,
                          confidence: _confidence,
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: _simulate,
              icon: const Icon(Icons.center_focus_strong),
              label: const Text('Προσομοίωση αναγνώρισης'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Κάρτα πληροφοριών πάνω από την κάμερα.
class _Overlay extends StatelessWidget {
  const _Overlay({required this.exhibit, required this.confidence});

  final Exhibit exhibit;
  final double confidence;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Card(
      child: ListTile(
        title: Text(exhibit.title, style: text.titleMedium),
        subtitle: Text(
          '${exhibit.creator}\nΒεβαιότητα ${(confidence * 100).round()}%',
        ),
        isThreeLine: true,
        trailing: const Icon(Icons.chevron_right),
        onTap: () => openScreen(context, ExhibitDetailScreen(exhibit: exhibit)),
      ),
    );
  }
}
