/// Ο χώρος ή ο όροφος (πίνακας `zones` της βάσης). Όλοι οι όροφοι του μουσείου
/// έχουν το ίδιο μέγεθος και το ίδιο σύστημα συντεταγμένων (x, y σε μέτρα).
class Zone {
  const Zone({
    required this.id,
    required this.name,
    required this.widthM,
    required this.depthM,
    this.level = 0,
    this.elevationM = 0,
  });

  /// Τα κλειδιά του JSON είναι ίδια με τις στήλες της βάσης,
  /// ώστε το ίδιο fromJson να δουλεύει και με το Supabase.
  factory Zone.fromJson(Map<String, dynamic> json) => Zone(
        id: json['id'].toString(),
        name: json['name'] as String,
        widthM: (json['width_m'] as num).toDouble(),
        depthM: (json['depth_m'] as num).toDouble(),
        level: (json['level'] as num?)?.toInt() ?? 0,
        elevationM: (json['elevation_m'] as num?)?.toDouble() ?? 0,
      );

  final String id;
  final String name;
  final double widthM;
  final double depthM;

  /// Αριθμός ορόφου: -1 ανασκαφή, 0 ισόγειο, 1, 2, 3.
  final int level;

  /// Υψόμετρο του δαπέδου σε μέτρα (για το 3D μοντέλο).
  final double elevationM;
}
