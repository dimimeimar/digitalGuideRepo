/// Ορθογώνιο εμπόδιο στην κάτοψη (βιτρίνα, τοίχος, τραπέζι booth). Πίνακας `obstacles`.
/// Η διαδρομή πλοήγησης δεν περνά από μέσα του.
class Obstacle {
  const Obstacle({
    required this.id,
    required this.zoneId,
    required this.x,
    required this.y,
    required this.w,
    required this.h,
    this.label = '',
  });

  factory Obstacle.fromJson(Map<String, dynamic> json) => Obstacle(
        id: json['id'].toString(),
        zoneId: json['zone_id'].toString(),
        label: (json['label'] as String?) ?? '',
        x: (json['x'] as num).toDouble(),
        y: (json['y'] as num).toDouble(),
        w: (json['w'] as num).toDouble(),
        h: (json['h'] as num).toDouble(),
      );

  final String id;
  final String zoneId;
  final String label;

  /// Πάνω αριστερή γωνία, πλάτος και βάθος, σε μέτρα.
  final double x;
  final double y;
  final double w;
  final double h;
}
