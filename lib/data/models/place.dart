/// Σημείο στο μουσείο: ο όροφος (ζώνη) και η θέση στην κάτοψή του, σε μέτρα.
/// Η πλοήγηση δουλεύει με Place, γιατί η απόσταση ανάμεσα σε δύο σημεία
/// εξαρτάται από τον όροφο (σκάλες, κυλιόμενες, ασανσέρ).
class Place {
  const Place(this.zoneId, this.x, this.y);

  final String zoneId;
  final double x;
  final double y;

  @override
  bool operator ==(Object other) =>
      other is Place && other.zoneId == zoneId && other.x == x && other.y == y;

  @override
  int get hashCode => Object.hash(zoneId, x, y);

  @override
  String toString() => 'Place($zoneId, $x, $y)';
}
