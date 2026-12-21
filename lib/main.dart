import 'package:flutter/widgets.dart';

import 'app.dart';
import 'core/app_scope.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Όταν στηθεί το Supabase, εδώ αλλάζει μόνο αυτή η γραμμή.
  final services = AppServices.fake();
  await services.catalog.load();
  runApp(DigitalGuideApp(services: services));
}
