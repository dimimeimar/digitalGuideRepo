import 'dart:typed_data';

/// Αποτέλεσμα αναγνώρισης: ποιο έκθεμα και με πόση βεβαιότητα (0 έως 1).
class Recognition {
  const Recognition({required this.exhibitId, required this.confidence});

  final String exhibitId;
  final double confidence;
}

/// Αναγνώριση εκθέματος από καρέ κάμερας.
/// Σήμερα: FakeRecognitionService. Αργότερα: μοντέλο TFLite (MobileNet ή EfficientNet).
abstract class RecognitionService {
  /// Επιστρέφει το πιο πιθανό έκθεμα, ή null αν δεν αναγνωρίζεται τίποτα.
  Future<Recognition?> recognise(Uint8List frame);
}
