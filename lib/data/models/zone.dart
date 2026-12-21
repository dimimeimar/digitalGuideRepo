/// Ο χώρος ή η αίθουσα (πίνακας `zones` της βάσης).
class Zone {
  const Zone({
    required this.id,
    required this.name,
    required this.widthM,
    required this.depthM,
  });

  /// Τα κλειδιά του JSON είναι ίδια με τις στήλες της βάσης,
  /// ώστε το ίδιο fromJson να δουλεύει και με το Supabase.
  factory Zone.fromJson(Map<String, dynamic> json) => Zone(
        id: json['id'].toString(),
        name: json['name'] as String,
        widthM: (json['width_m'] as num).toDouble(),
        depthM: (json['depth_m'] as num).toDouble(),
      );

  final String id;
  final String name;
  final double widthM;
  final double depthM;
}
