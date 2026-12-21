import 'package:digital_guide/app.dart';
import 'package:digital_guide/core/app_scope.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fixtures.dart';

void main() {
  testWidgets('σύνδεση με τον δοκιμαστικό λογαριασμό ανοίγει την αρχική',
      (tester) async {
    final services = AppServices.fake(
      latency: Duration.zero,
      loader: fixtureLoader,
    );
    await services.catalog.load();

    await tester.pumpWidget(DigitalGuideApp(services: services));
    expect(find.text('Ξέχασα τον κωδικό μου'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).at(0), 'demo@demo.gr');
    await tester.enterText(find.byType(TextFormField).at(1), '123456');
    await tester.tap(find.widgetWithText(FilledButton, 'Σύνδεση'));
    await tester.pumpAndSettle();

    expect(find.text('Είδατε πρόσφατα'), findsOneWidget);
  });
}
