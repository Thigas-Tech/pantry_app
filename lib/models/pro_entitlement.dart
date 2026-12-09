/// Locally cached Pro entitlement; v1 validates client-side only (purchase
/// token hash), a documented residual risk since there is no backend yet.
library;

import 'dart:convert';

/// A locally cached Pro entitlement (purchase proof).
///
/// There is no backend in v1, so the entitlement is validated client-side
/// only: the product id, purchase date and a hash of the purchase's
/// `serverVerificationData` are persisted in SharedPreferences and restored
/// via Play Billing's `restorePurchases()` on every launch. This is
/// acceptable for v1 precisely because no server-side check exists; the
/// residual risk (rooted devices forging it) is documented in
/// `docs/plans/monetization-plan-proofread.md`.
class ProEntitlement {
  /// Creates an entitlement record.
  const ProEntitlement({
    required this.productId,
    required this.purchasedAt,
    required this.verificationHash,
  });

  /// Creates an entitlement from a JSON map (SharedPreferences storage).
  factory ProEntitlement.fromJson(Map<String, dynamic> json) => ProEntitlement(
    productId: json['productId'] as String,
    purchasedAt: json['purchasedAt'] as int,
    verificationHash: json['verificationHash'] as String,
  );

  /// The Play Billing product id that granted Pro (see `AppConfig`).
  final String productId;

  /// Purchase/restore timestamp, epoch milliseconds.
  final int purchasedAt;

  /// Hash of the purchase's server verification data (never the raw token,
  /// which must not be logged or persisted).
  final String verificationHash;

  /// Serializes to a JSON map for SharedPreferences.
  Map<String, dynamic> toJson() => {
    'productId': productId,
    'purchasedAt': purchasedAt,
    'verificationHash': verificationHash,
  };

  /// Serializes to a JSON string for SharedPreferences.
  String toJsonString() => jsonEncode(toJson());

  /// Parses a JSON string from SharedPreferences; null when absent/invalid.
  static ProEntitlement? fromJsonString(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return null;
      final productId = decoded['productId'];
      final purchasedAt = decoded['purchasedAt'];
      final hash = decoded['verificationHash'];
      if (productId is! String || purchasedAt is! int || hash is! String) {
        return null;
      }
      return ProEntitlement(
        productId: productId,
        purchasedAt: purchasedAt,
        verificationHash: hash,
      );
    } on FormatException {
      return null;
    }
  }
}
