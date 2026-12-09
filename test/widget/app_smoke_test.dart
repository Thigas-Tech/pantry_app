/// Widget smoke test: the app boots into the shell with overridden providers
/// (in-memory db, fake gateways).
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pantry_app/app.dart';
import 'package:pantry_app/database/database_helper.dart';
import 'package:pantry_app/models/pantry.dart';
import 'package:pantry_app/providers/connectivity_provider.dart';
import 'package:pantry_app/providers/database_provider.dart';
import 'package:pantry_app/providers/entitlement_provider.dart';
import 'package:pantry_app/providers/inventory_provider.dart';
import 'package:pantry_app/providers/notification_provider.dart';
import 'package:pantry_app/providers/pantry_provider.dart';
import 'package:pantry_app/providers/shopping_list_provider.dart';
import 'package:pantry_app/services/notification_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../fakes/fake_purchase_gateway.dart';

class _MockNotificationService extends Mock implements NotificationService {}

void main() {
  setUpAll(sqfliteFfiInit);

  testWidgets('app boots to the pantry shell with bottom navigation', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final helper = DatabaseHelper(
      databaseFactory: databaseFactoryFfi,
      inMemory: true,
    );
    addTearDown(helper.close);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseHelperProvider.overrideWithValue(helper),
          // Avoid the real InternetConnectionChecker timer in tests.
          connectivityProvider.overrideWith((ref) => Stream.value(true)),
          notificationServiceProvider.overrideWithValue(
            _MockNotificationService(),
          ),
          pantriesProvider.overrideWith(
            (ref) async => [const Pantry(id: 1, name: 'Home', createdAt: 0)],
          ),
          inventoryListProvider.overrideWith((ref) async => []),
          shoppingBadgeProvider.overrideWith((ref) async => 0),
          // Avoid the real Play Billing channel in tests.
          purchaseGatewayProvider.overrideWith(
            (ref) => FakePurchaseGateway(available: false),
          ),
        ],
        child: const PantryApp(),
      ),
    );
    // The scanner tab keeps a camera stream alive, so pump fixed frames
    // instead of pumpAndSettle.
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    // Bottom navigation with the four tabs.
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('Pantry'), findsWidgets);
    expect(find.text('Scan'), findsWidgets);
    expect(find.text('Shopping'), findsWidgets);
    expect(find.text('Settings'), findsWidgets);

    // Empty pantry state on first launch.
    expect(find.text('Your pantry is empty'), findsOneWidget);
  });
}
