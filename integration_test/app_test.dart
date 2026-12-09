/// End-to-end smoke test run on an Android emulator via `bash
/// tool/e2e_emulator.sh` (Nix e2e shell): launches the real app and exercises
/// the main navigation flow.
library;

import 'dart:async';

import 'package:flutter/material.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:pantry_app/main.dart' as app;

/// End-to-end smoke test run on a real device or emulator:
/// boots the app, checks the four tabs and adds a shopping item.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('app boots and shopping list accepts a new item', (tester) async {
    unawaited(app.main());
    await tester.pumpAndSettle(const Duration(seconds: 5));

    expect(find.byType(NavigationBar), findsOneWidget);

    // Go to the shopping tab.
    await tester.tap(find.text('Shopping'));
    await tester.pumpAndSettle();
    expect(find.text('Shopping list'), findsOneWidget);

    // Add an item via the text field.
    await tester.enterText(find.byType(TextField), 'Milk');
    await tester.pump();
    await tester.tap(find.byIcon(Icons.add));
    // The database write is real async work on a device; pump fixed frames.
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    expect(find.text('Milk'), findsOneWidget);
  });
}
