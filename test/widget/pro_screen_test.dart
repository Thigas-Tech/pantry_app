/// Widget tests for the paywall screen: product list, purchase/restore states
/// with a fake PurchaseGateway.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pantry_app/l10n/app_localizations.dart';
import 'package:pantry_app/providers/entitlement_provider.dart';
import 'package:pantry_app/screens/pro_screen.dart';
import 'package:pantry_app/services/purchase_gateway.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../fakes/fake_purchase_gateway.dart';

Widget _wrap(Widget child, FakePurchaseGateway gateway) => ProviderScope(
  overrides: [
    purchaseGatewayProvider.overrideWith((ref) => gateway),
    proProductIdsProvider.overrideWith(
      (ref) => ['pro_monthly', 'pro_lifetime'],
    ),
  ],
  child: MaterialApp(
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: child,
  ),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const products = [
    StoreProduct(
      id: 'pro_monthly',
      title: 'Pro monthly',
      description: 'All Pro features for a month',
      price: r'R$ 14,90',
      currencyCode: 'BRL',
    ),
    StoreProduct(
      id: 'pro_lifetime',
      title: 'Pro lifetime',
      description: 'All Pro features forever',
      price: r'R$ 149,90',
      currencyCode: 'BRL',
    ),
  ];

  testWidgets('lists products with prices and starts a purchase', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final gateway = FakePurchaseGateway(products: products);
    await tester.pumpWidget(_wrap(const ProScreen(), gateway));
    await tester.pumpAndSettle();

    expect(find.text('Pro monthly'), findsOneWidget);
    expect(find.text(r'R$ 14,90'), findsOneWidget);
    expect(find.text('Pro lifetime'), findsOneWidget);

    await tester.tap(find.text(r'R$ 149,90'));
    await tester.pumpAndSettle();
    expect(gateway.purchases, ['pro_lifetime']);
  });

  testWidgets('shows the active state when already Pro', (tester) async {
    SharedPreferences.setMockInitialValues({
      'entitlement_pro':
          '{"productId":"pro_lifetime","purchasedAt":1,"verificationHash":"h"}',
    });
    final gateway = FakePurchaseGateway(products: products);
    await tester.pumpWidget(_wrap(const ProScreen(), gateway));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('Pantry Pro is active'), findsOneWidget);
    expect(find.text(r'R$ 14,90'), findsNothing);
  });

  testWidgets('shows unavailable message when there are no products', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final gateway = FakePurchaseGateway(products: const []);
    await tester.pumpWidget(_wrap(const ProScreen(), gateway));
    await tester.pumpAndSettle();

    expect(
      find.text('Pro products are not available right now'),
      findsOneWidget,
    );
  });

  testWidgets('restore button calls the gateway', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final gateway = FakePurchaseGateway(products: products);
    await tester.pumpWidget(_wrap(const ProScreen(), gateway));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Restore purchases'));
    await tester.pumpAndSettle();
    expect(gateway.restoreCalls, 1);
    expect(find.text('Purchases restored'), findsOneWidget);
  });
}
