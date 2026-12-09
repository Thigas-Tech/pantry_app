/// Card for one inventory entry on the home screen: cached image, name,
/// quantity, expiry chip and Nutri-Score badge.
library;

import 'package:flutter/material.dart';
import 'package:pantry_app/l10n/app_localizations.dart';
import 'package:pantry_app/models/inventory_entry.dart';
import 'package:pantry_app/utils/date_helpers.dart';
import 'package:pantry_app/widgets/cached_product_image.dart';
import 'package:pantry_app/widgets/nutriscore_badge.dart';

/// A card showing one inventory entry on the home screen.
class InventoryCard extends StatelessWidget {
  /// Creates the card for [entry], calling [onTap] when pressed.
  const InventoryCard({required this.entry, required this.onTap, super.key});

  /// The joined item + product to display.
  final InventoryEntry entry;

  /// Tap callback (opens the product detail).
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final expiry = parseExpiryDate(entry.item.expiryDate);
    final expired = isExpired(expiry);
    final soon = isExpiringSoon(expiry);
    final colorScheme = Theme.of(context).colorScheme;
    final statusColor = expired
        ? colorScheme.error
        : soon
        ? colorScheme.tertiary
        : null;
    return Card(
      child: ListTile(
        onTap: onTap,
        leading: entry.product.imageUrl == null
            ? const CircleAvatar(child: Icon(Icons.inventory_2_outlined))
            : ClipOval(
                child: CachedProductImage(
                  barcode: entry.item.barcode,
                  url: entry.product.imageUrl!,
                  width: 40,
                  height: 40,
                ),
              ),
        title: Row(
          children: [
            Expanded(
              child: Text(
                entry.product.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            NutriScoreBadge(grade: entry.product.nutriscoreGrade),
          ],
        ),
        subtitle: Text(
          _subtitle(l10n, expiry, expired, soon),
          style: statusColor == null
              ? null
              : TextStyle(color: statusColor, fontWeight: FontWeight.w600),
        ),
        trailing: Text('${entry.item.quantity} ${entry.item.unit}'),
      ),
    );
  }

  String _subtitle(
    AppLocalizations l10n,
    DateTime? expiry,
    bool expired,
    bool soon,
  ) {
    final parts = <String>[entry.item.location];
    if (expiry != null) {
      final date = '${expiry.day}/${expiry.month}/${expiry.year}';
      if (expired) {
        parts.add('${l10n.expired} · $date');
      } else if (soon) {
        parts.add('${l10n.expiringSoon} · $date');
      } else {
        parts.add(date);
      }
    }
    return parts.join(' · ');
  }
}
