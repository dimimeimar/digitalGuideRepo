enum ExhibitKind { exhibit, booth }

/// Έκθεμα ή booth (πίνακας `exhibits` της βάσης).
class Exhibit {
  const Exhibit({
    required this.id,
    required this.zoneId,
    required this.kind,
    required this.title,
    required this.creator,
    required this.period,
    required this.description,
    required this.posX,
    required this.posY,
    required this.visitMinutes,
    required this.tags,
  });

  factory Exhibit.fromJson(Map<String, dynamic> json) => Exhibit(
        // Στη βάση τα id είναι αριθμοί, στα fake JSON κείμενο. Εδώ γίνονται πάντα String.
        id: json['id'].toString(),
        zoneId: json['zone_id'].toString(),
        kind: ExhibitKind.values.byName(json['kind'] as String),
        title: json['title'] as String,
        creator: json['creator'] as String,
        period: (json['period'] as String?) ?? '',
        description: json['description'] as String,
        posX: (json['pos_x'] as num).toDouble(),
        posY: (json['pos_y'] as num).toDouble(),
        visitMinutes: json['visit_minutes'] as int,
        tags: {
          for (final tag in json['tags'] as List<dynamic>) tag as String,
        },
      );

  final String id;
  final String zoneId;
  final ExhibitKind kind;
  final String title;
  final String creator;
  final String period;
  final String description;

  /// Θέση στην κάτοψη της ζώνης, σε μέτρα.
  final double posX;
  final double posY;
  final int visitMinutes;
  final Set<String> tags;

  bool get isBooth => kind == ExhibitKind.booth;
}
