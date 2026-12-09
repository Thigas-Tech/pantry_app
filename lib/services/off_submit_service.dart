/// Submits user-created products and product photos to Open Food Facts via the
/// official openfoodfacts-dart client; credentials come from --dart-define (CI
/// secrets) and the service is a no-op when they are absent.
library;

import 'dart:io';

import 'package:openfoodfacts/openfoodfacts.dart';
import 'package:pantry_app/models/product.dart' as model;
import 'package:pantry_app/utils/logger.dart';

/// Submits user-created products and product photos to Open Food Facts
/// using the official `openfoodfacts` Dart client.
///
/// Credentials come from `--dart-define=OFF_USER_ID=... --dart-define=
/// OFF_PASSWORD=...` (in CI they are repository secrets). When they are
/// absent the service is a no-op and returns null, so the app keeps working
/// fully offline / unauthenticated.
class OffSubmitService {
  /// Creates the service. Credentials default to the `--dart-define` values.
  OffSubmitService({String? userId, String? password})
    : _userId =
          userId ??
          // ignore: do_not_use_environment — intentional --dart-define usage.
          const String.fromEnvironment('OFF_USER_ID'),
      _password =
          password ??
          // ignore: do_not_use_environment — intentional --dart-define usage.
          const String.fromEnvironment('OFF_PASSWORD');

  static const String _userAgent =
      'PantryApp/1.0 (offline-first pantry manager)';

  final String _userId;
  final String _password;

  /// The OFF account used for writes, or null when credentials are missing.
  User? get _user => _userId.isEmpty || _password.isEmpty
      ? null
      : User(userId: _userId, password: _password);

  /// True when OFF write credentials are configured.
  bool get isConfigured => _user != null;

  /// Uploads [product] (a manually created product) to Open Food Facts.
  ///
  /// Returns the API [Status], or null when the service is not configured.
  Future<Status?> submitProduct(model.Product product) async {
    final user = _user;
    if (user == null) {
      logWarning('OFF submit skipped: OFF_USER_ID/OFF_PASSWORD not set');
      return null;
    }
    final offProduct = Product()
      ..barcode = product.barcode
      ..productName = product.name
      ..brands = product.brand
      ..quantity = product.quantity
      ..ingredientsText = product.ingredients
      ..categories = product.category;
    final status = await OpenFoodAPIClient.saveProduct(
      user,
      offProduct,
      language: OpenFoodFactsLanguage.ENGLISH,
    );
    logInfo(
      'OFF submit product ${product.barcode}: '
      '${status.statusVerbose ?? status.status}',
    );
    return status;
  }

  /// Uploads [imageFile] as the front image of the product with
  /// [barcode]. Returns the API [Status], or null when not configured.
  Future<Status?> submitProductImage(String barcode, File imageFile) async {
    final user = _user;
    if (user == null) {
      logWarning('OFF image upload skipped: OFF_USER_ID/OFF_PASSWORD not set');
      return null;
    }
    final image = SendImage(
      barcode: barcode,
      imageField: ImageField.FRONT,
      imageUri: imageFile.uri,
    );
    final status = await OpenFoodAPIClient.addProductImage(user, image);
    logInfo(
      'OFF submit image for $barcode: '
      '${status.statusVerbose ?? status.status}',
    );
    return status;
  }

  /// The User-Agent the underlying client sends (exposed for tests).
  String get userAgent => _userAgent;
}
