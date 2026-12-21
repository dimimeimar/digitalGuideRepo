import 'package:digital_guide/data/fake/fake_activity_repository.dart';
import 'package:digital_guide/data/fake/fake_auth_repository.dart';
import 'package:digital_guide/data/fake/fake_catalog_repository.dart';
import 'package:digital_guide/data/models/exhibit.dart';
import 'package:digital_guide/data/repositories/auth_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fixtures.dart';

void main() {
  group('FakeAuthRepository', () {
    late FakeAuthRepository auth;

    setUp(() => auth = FakeAuthRepository(latency: Duration.zero));

    test('συνδέει τον δοκιμαστικό λογαριασμό', () async {
      await auth.signIn('demo@demo.gr', '123456');
      expect(auth.isLoggedIn, isTrue);
      expect(auth.currentUser?.displayName, 'Demo Χρήστης');
    });

    test('απορρίπτει λάθος κωδικό', () async {
      await expectLater(
        auth.signIn('demo@demo.gr', 'λάθος'),
        throwsA(isA<AuthException>()),
      );
      expect(auth.isLoggedIn, isFalse);
    });

    test('η εγγραφή συνδέει αμέσως και επιτρέπει μετέπειτα σύνδεση', () async {
      await auth.signUp('Νέος', 'nea@test.gr', 'abcdef');
      expect(auth.isLoggedIn, isTrue);
      expect(auth.currentUser?.displayName, 'Νέος');
      await auth.signOut();
      await auth.signIn('NEA@test.gr', 'abcdef');
      expect(auth.currentUser?.displayName, 'Νέος');
    });

    test('δεν δέχεται email που υπάρχει ήδη', () async {
      await expectLater(
        auth.signUp('Άλλος', 'demo@demo.gr', 'abcdef'),
        throwsA(isA<AuthException>()),
      );
    });

    test('αλλάζει το όνομα και αποσυνδέει', () async {
      await auth.signIn('demo@demo.gr', '123456');
      await auth.updateDisplayName('Καινούργιο');
      expect(auth.currentUser?.displayName, 'Καινούργιο');
      await auth.signOut();
      expect(auth.currentUser, isNull);
    });
  });

  group('FakeCatalogRepository', () {
    test('φορτώνει ζώνες και εκθέματα', () async {
      final catalog = FakeCatalogRepository(loader: fixtureLoader);
      await catalog.load();
      expect(catalog.zones, hasLength(1));
      expect(catalog.exhibits, hasLength(2));
      expect(catalog.exhibitById('b1')?.kind, ExhibitKind.booth);
      expect(catalog.exhibitById('δεν-υπάρχει'), isNull);
      expect(catalog.zoneName('z1'), 'Αίθουσα Τεστ');
      expect(catalog.zoneName('άγνωστη'), 'άγνωστη');
    });
  });

  group('FakeActivityRepository', () {
    test('δεν γράφει διπλά το ίδιο έκθεμα συνεχόμενα', () async {
      final activity = FakeActivityRepository();
      final a = makeExhibit('a');
      final b = makeExhibit('b');
      await activity.recordScan(a);
      await activity.recordScan(a);
      await activity.recordScan(b);
      expect(activity.history.map((s) => s.exhibit.id), ['b', 'a']);
    });

    test('εναλλάσσει αγαπημένα και ενδιαφέροντα', () async {
      final activity = FakeActivityRepository();
      await activity.toggleFavorite('a');
      expect(activity.favoriteIds, {'a'});
      await activity.toggleFavorite('a');
      expect(activity.favoriteIds, isEmpty);
      await activity.toggleInterest('Ζωγραφική');
      expect(activity.interests, {'Ζωγραφική'});
    });
  });
}
