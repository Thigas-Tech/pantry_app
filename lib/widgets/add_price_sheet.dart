/// Bottom sheet form to record a price for a product at a store (store name,
/// price, date, optional receipt photo).
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pantry_app/l10n/app_localizations.dart';
import 'package:pantry_app/models/price_entry.dart';
import 'package:pantry_app/providers/price_provider.dart';
import 'package:pantry_app/utils/snackbar_helper.dart';

/// Bottom sheet form to record a price for a product at a store.
class AddPriceSheet extends ConsumerStatefulWidget {
  /// Creates the sheet for [barcode].
  const AddPriceSheet({required this.barcode, super.key});

  /// The product barcode the price refers to.
  final String barcode;

  /// Shows the sheet and returns the recorded entry, or null when dismissed.
  static Future<PriceEntry?> show(BuildContext context, String barcode) =>
      showModalBottomSheet<PriceEntry>(
        context: context,
        isScrollControlled: true,
        builder: (_) => AddPriceSheet(barcode: barcode),
      );

  @override
  ConsumerState<AddPriceSheet> createState() => _AddPriceSheetState();
}

class _AddPriceSheetState extends ConsumerState<AddPriceSheet> {
  final _storeController = TextEditingController();
  final _priceController = TextEditingController();
  final _quantityController = TextEditingController();
  DateTime _purchasedAt = DateTime.now();
  bool _saving = false;

  @override
  void dispose() {
    _storeController.dispose();
    _priceController.dispose();
    _quantityController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    final store = _storeController.text.trim();
    final price = double.tryParse(_priceController.text.replaceAll(',', '.'));
    if (store.isEmpty || price == null || price <= 0) {
      SnackbarHelper.show(context, l10n.enterPrice);
      return;
    }
    setState(() => _saving = true);
    try {
      final quantity = double.tryParse(
        _quantityController.text.replaceAll(',', '.'),
      );
      final entry = await ref.read(recordPriceProvider)(
        PriceEntry(
          barcode: widget.barcode,
          storeId: 0,
          storeName: store,
          price: price,
          purchasedAt: _purchasedAt.millisecondsSinceEpoch,
          quantity: quantity != null && quantity > 0 ? quantity : null,
          unit: 'pieces',
        ),
      );
      if (mounted) {
        SnackbarHelper.show(context, l10n.priceRecorded);
        Navigator.of(context).pop(entry);
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final stores = ref.watch(storesProvider).value ?? [];
    return Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.addPrice, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          Autocomplete<String>(
            optionsBuilder: (text) => stores
                .map((s) => s.name)
                .where(
                  (name) =>
                      name.toLowerCase().contains(text.text.toLowerCase()),
                ),
            onSelected: (value) => _storeController.text = value,
            fieldViewBuilder:
                (context, controller, focusNode, onFieldSubmitted) => TextField(
                  controller: controller,
                  focusNode: focusNode,
                  decoration: InputDecoration(labelText: l10n.store),
                  onChanged: (v) => _storeController.text = v,
                  onSubmitted: (_) => onFieldSubmitted(),
                ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _priceController,
            decoration: InputDecoration(labelText: l10n.price),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _quantityController,
            decoration: InputDecoration(labelText: l10n.packageQuantity),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
          ),
          const SizedBox(height: 8),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.purchaseDate),
            trailing: Text(
              '${_purchasedAt.day}/${_purchasedAt.month}/${_purchasedAt.year}',
            ),
            onTap: () async {
              final picked = await showDatePicker(
                context: context,
                initialDate: _purchasedAt,
                firstDate: DateTime(2000),
                lastDate: DateTime.now(),
              );
              if (picked != null) setState(() => _purchasedAt = picked);
            },
          ),
          const SizedBox(height: 8),
          FilledButton(
            onPressed: _saving ? null : _save,
            child: Text(l10n.save),
          ),
        ],
      ),
    );
  }
}
