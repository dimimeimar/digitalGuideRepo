import 'dart:typed_data';

import '../../domain/recognition_service.dart';
import '../repositories/catalog_repository.dart';

/// "Αναγνωρίζει" τα εκθέματα του καταλόγου με τη σειρά, αγνοώντας το καρέ.
class FakeRecognitionService implements RecognitionService {
  FakeRecognitionService(this._catalog);

  final CatalogRepository _catalog;
  int _next = 0;

  @override
  Future<Recognition?> recognise(Uint8List frame) async {
    final exhibits = _catalog.exhibits;
    if (exhibits.isEmpty) return null;
    final exhibit = exhibits[_next % exhibits.length];
    _next++;
    return Recognition(exhibitId: exhibit.id, confidence: 0.92);
  }
}
