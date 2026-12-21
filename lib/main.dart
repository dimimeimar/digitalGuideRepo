import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'app.dart';
import 'core/app_scope.dart';
import 'data/supabase/supabase_services.dart';

// Έρχονται από το env.json: flutter run --dart-define-from-file=env.json
const _supabaseUrl = String.fromEnvironment('SUPABASE_URL');
const _supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Χωρίς credentials η εφαρμογή τρέχει με δοκιμαστικά δεδομένα.
  final useSupabase = _supabaseUrl.isNotEmpty && _supabaseAnonKey.isNotEmpty;
  debugPrint(
    useSupabase
        ? 'Λειτουργία: Supabase'
        : 'Λειτουργία: δοκιμαστικά δεδομένα (δεν δόθηκε env.json)',
  );
  final services = useSupabase
      ? await createSupabaseServices(
          url: _supabaseUrl,
          anonKey: _supabaseAnonKey,
        )
      : AppServices.fake();

  try {
    await services.catalog.load();
  } catch (e) {
    // Χωρίς δίκτυο ή με λάθος ρύθμιση η εφαρμογή ανοίγει με άδειο κατάλογο.
    debugPrint('Δεν φορτώθηκε ο κατάλογος: $e');
  }
  runApp(DigitalGuideApp(services: services));
}
