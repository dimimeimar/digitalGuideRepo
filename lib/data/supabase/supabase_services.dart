import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../core/app_scope.dart';
import '../fake/fake_recognition_service.dart';
import 'supabase_activity_repository.dart';
import 'supabase_auth_repository.dart';
import 'supabase_catalog_repository.dart';

/// Συνδέεται στο Supabase και επιστρέφει τα services της εφαρμογής.
/// Η αναγνώριση παραμένει fake μέχρι να μπει το μοντέλο.
Future<AppServices> createSupabaseServices({
  required String url,
  required String anonKey,
}) async {
  await sb.Supabase.initialize(url: url, publishableKey: anonKey);
  final client = sb.Supabase.instance.client;
  final auth = SupabaseAuthRepository(client);
  final catalog = SupabaseCatalogRepository(client);
  return AppServices(
    auth: auth,
    catalog: catalog,
    activity: SupabaseActivityRepository(client, catalog, auth),
    recognition: FakeRecognitionService(catalog),
    usesBackend: true,
  );
}
