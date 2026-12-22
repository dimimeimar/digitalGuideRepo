/// Παροχή του μουσείου: είσοδος, WC, καφέ, ασανσέρ κ.λπ. (πίνακας `facilities`).
class Facility {
  const Facility({
    required this.id,
    required this.zoneId,
    required this.kind,
    required this.name,
    required this.nameEn,
    required this.posX,
    required this.posY,
  });

  factory Facility.fromJson(Map<String, dynamic> json) => Facility(
        id: json['id'].toString(),
        zoneId: json['zone_id'].toString(),
        kind: json['kind'] as String,
        name: json['name'] as String,
        nameEn: (json['name_en'] as String?) ?? '',
        posX: (json['pos_x'] as num).toDouble(),
        posY: (json['pos_y'] as num).toDouble(),
      );

  final String id;
  final String zoneId;

  /// entrance, wc, cafe, restaurant, shop, elevator, stairs, escalator, info, ...
  final String kind;
  final String name;
  final String nameEn;
  final double posX;
  final double posY;

  bool get isEntrance => kind == 'entrance';
}
