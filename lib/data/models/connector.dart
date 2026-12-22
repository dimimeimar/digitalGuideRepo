/// Κάθετη σύνδεση ανάμεσα σε δύο ορόφους: σκάλα, κυλιόμενη ή ασανσέρ (πίνακας `connectors`).
class Connector {
  const Connector({
    required this.id,
    required this.name,
    required this.kind,
    required this.fromZoneId,
    required this.fromX,
    required this.fromY,
    required this.toZoneId,
    required this.toX,
    required this.toY,
    required this.extraM,
    required this.bidirectional,
    required this.accessible,
  });

  factory Connector.fromJson(Map<String, dynamic> json) => Connector(
        id: json['id'].toString(),
        name: (json['name'] as String?) ?? '',
        kind: json['kind'] as String,
        fromZoneId: json['from_zone_id'].toString(),
        fromX: (json['from_x'] as num).toDouble(),
        fromY: (json['from_y'] as num).toDouble(),
        toZoneId: json['to_zone_id'].toString(),
        toX: (json['to_x'] as num).toDouble(),
        toY: (json['to_y'] as num).toDouble(),
        extraM: (json['extra_m'] as num?)?.toDouble() ?? 0,
        bidirectional: (json['bidirectional'] as bool?) ?? true,
        accessible: (json['accessible'] as bool?) ?? false,
      );

  final String id;
  final String name;

  /// stairs, escalator ή elevator.
  final String kind;
  final String fromZoneId;
  final double fromX;
  final double fromY;
  final String toZoneId;
  final double toX;
  final double toY;

  /// Ισοδύναμα μέτρα για την άνοδο ή την αναμονή (σκάλα 25, κυλιόμενη 15, ασανσέρ 40+).
  final double extraM;

  /// false για κυλιόμενες, που πηγαίνουν μόνο προς μία κατεύθυνση.
  final bool bidirectional;
  final bool accessible;

  /// Ελληνική ονομασία του είδους.
  String get kindLabel => switch (kind) {
        'stairs' => 'Σκάλα',
        'escalator' => 'Κυλιόμενη',
        'elevator' => 'Ασανσέρ',
        _ => kind,
      };
}
