import 'package:flutter/widgets.dart';

import '../data/fake/fake_activity_repository.dart';
import '../data/fake/fake_auth_repository.dart';
import '../data/fake/fake_catalog_repository.dart';
import '../data/fake/fake_recognition_service.dart';
import '../data/repositories/activity_repository.dart';
import '../data/repositories/auth_repository.dart';
import '../data/repositories/catalog_repository.dart';
import '../domain/museum_router.dart';
import '../domain/recognition_service.dart';
import '../domain/recommender.dart';

/// Όλες οι υπηρεσίες της εφαρμογής σε ένα σημείο.
/// Για να περάσουμε στο Supabase φτιάχνουμε άλλο AppServices (π.χ. AppServices.supabase())
/// και δεν αλλάζει καμία οθόνη.
class AppServices {
  AppServices({
    required this.auth,
    required this.catalog,
    required this.activity,
    required this.recognition,
    this.recommender = const Recommender(),
    this.usesBackend = false,
  });

  /// Όλα με δοκιμαστικά δεδομένα.
  factory AppServices.fake({Duration? latency, AssetLoader? loader}) {
    final catalog = FakeCatalogRepository(loader: loader);
    return AppServices(
      auth: latency == null
          ? FakeAuthRepository()
          : FakeAuthRepository(latency: latency),
      catalog: catalog,
      activity: FakeActivityRepository(),
      recognition: FakeRecognitionService(catalog),
    );
  }

  final AuthRepository auth;
  final CatalogRepository catalog;
  final ActivityRepository activity;
  final RecognitionService recognition;
  final Recommender recommender;

  /// true όταν τα δεδομένα έρχονται από το Supabase, false στο fake mode.
  final bool usesBackend;

  MuseumRouter? _router;
  String? _routerKey;

  /// Ο υπολογισμός διαδρομών για όλο το μουσείο. Μοιράζεται ανάμεσα στο πλάνο και τον χάρτη,
  /// ώστε να μην ξαναϋπολογίζονται οι αποστάσεις. Ξαναφτιάχνεται αν αλλάξει ο κατάλογος.
  MuseumRouter get router {
    final key = '${catalog.zones.length}|${catalog.obstacles.length}|'
        '${catalog.connectors.length}';
    if (_router == null || _routerKey != key) {
      _router = MuseumRouter(
        zones: catalog.zones,
        obstacles: catalog.obstacles,
        connectors: catalog.connectors,
      );
      _routerKey = key;
    }
    return _router!;
  }
}

/// Δίνει τα services σε όλα τα widgets: `AppScope.of(context).catalog`.
class AppScope extends InheritedWidget {
  const AppScope({super.key, required this.services, required super.child});

  final AppServices services;

  static AppServices of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'Λείπει το AppScope πάνω από αυτό το widget');
    return scope!.services;
  }

  @override
  bool updateShouldNotify(AppScope oldWidget) => services != oldWidget.services;
}
