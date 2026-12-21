import 'exhibit.dart';

/// Μία αναγνώριση εκθέματος από τον χρήστη (πίνακας `scans`).
class Scan {
  const Scan({
    required this.exhibit,
    required this.scannedAt,
    this.confidence = 1.0,
  });

  final Exhibit exhibit;
  final DateTime scannedAt;
  final double confidence;
}
