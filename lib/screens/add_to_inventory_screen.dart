/// Form to add a scanned product to the active pantry (quantity, unit, expiry
/// date, location) or to edit an existing item; schedules the expiry
/// notifications.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pantry_app/l10n/app_localizations.dart';
import 'package:pantry_app/models/inventory_item.dart';
import 'package:pantry_app/models/product.dart';
import 'package:pantry_app/providers/inventory_provider.dart';
import 'package:pantry_app/providers/notification_provider.dart';
import 'package:pantry_app/providers/pantry_provider.dart';
import 'package:pantry_app/providers/settings_provider.dart';
import 'package:pantry_app/utils/date_helpers.dart';
import 'package:pantry_app/utils/snackbar_helper.dart';

/// Form to add a product to the active pantry (quantity, unit, expiry,
/// location) or to edit an existing item.
class AddToInventoryScreen extends ConsumerStatefulWidget {
  /// Creates the screen for [product], optionally editing [existing].
  const AddToInventoryScreen({required this.product, super.key, this.existing});

  /// The product being added.
  final Product product;

  /// The existing item when editing.
  final InventoryItem? existing;

  @override
  ConsumerState<AddToInventoryScreen> createState() =>
      _AddToInventoryScreenState();
}

class _AddToInventoryScreenState extends ConsumerState<AddToInventoryScreen> {
  final _quantityController = TextEditingController(text: '1');
  String _unit = 'pieces';
  String _location = 'pantry';
  DateTime? _expiry;
  final _notesController = TextEditingController();

  static const _units = ['pieces', 'g', 'kg', 'ml', 'L'];
  static const _locations = ['pantry', 'fridge', 'freezer'];

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    if (existing != null) {
      _quantityController.text = existing.quantity.toString();
      _unit = existing.unit;
      _location = existing.location;
      _expiry = parseExpiryDate(existing.expiryDate);
      _notesController.text = existing.notes ?? '';
    }
  }

  @override
  void dispose() {
    _quantityController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.product.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextFormField(
            controller: _quantityController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(labelText: l10n.quantity),
          ),
          const SizedBox(height: 12),
          DropdownMenu<String>(
            initialSelection: _unit,
            label: Text(l10n.unit),
            dropdownMenuEntries: _units
                .map(
                  (u) =>
                      DropdownMenuEntry(value: u, label: _unitLabel(l10n, u)),
                )
                .toList(),
            onSelected: (v) => setState(() => _unit = v ?? 'pieces'),
          ),
          const SizedBox(height: 12),
          DropdownMenu<String>(
            initialSelection: _location,
            label: Text(l10n.location),
            dropdownMenuEntries: _locations
                .map(
                  (l) => DropdownMenuEntry(
                    value: l,
                    label: _locationLabel(l10n, l),
                  ),
                )
                .toList(),
            onSelected: (v) => setState(() => _location = v ?? 'pantry'),
          ),
          const SizedBox(height: 12),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.calendar_today),
            title: Text(
              _expiry == null
                  ? l10n.noExpiryDate
                  : '${_expiry!.day}/${_expiry!.month}/${_expiry!.year}',
            ),
            trailing: _expiry == null
                ? TextButton(
                    onPressed: () => _pickDate(context),
                    child: Text(l10n.selectDate),
                  )
                : IconButton(
                    icon: const Icon(Icons.clear),
                    onPressed: () => setState(() => _expiry = null),
                  ),
            onTap: () => _pickDate(context),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _notesController,
            decoration: InputDecoration(labelText: l10n.notes),
            maxLines: 2,
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            icon: const Icon(Icons.save),
            label: Text(l10n.save),
            onPressed: _save,
          ),
        ],
      ),
    );
  }

  Future<void> _pickDate(BuildContext context) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 10),
      initialDate: _expiry ?? now,
    );
    if (picked != null) setState(() => _expiry = picked);
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    final quantity = double.tryParse(_quantityController.text.trim());
    if (quantity == null || quantity <= 0) {
      SnackbarHelper.showError(context, l10n.quantity);
      return;
    }
    final inventoryId = ref.read(activeInventoryProvider);
    final existing = widget.existing;
    final item = InventoryItem(
      id: existing?.id ?? 0,
      barcode: widget.product.barcode,
      inventoryId: inventoryId,
      quantity: quantity,
      unit: _unit,
      expiryDate: _expiry == null ? null : _formatDate(_expiry!),
      location: _location,
      notes: _notesController.text.trim().isEmpty
          ? null
          : _notesController.text.trim(),
      dateAdded: existing?.dateAdded,
    );
    if (existing == null) {
      final id = await addInventoryItem(ref, item);
      await _reschedule(item.copyWith(id: id));
    } else {
      await updateInventoryItem(ref, item);
      await _reschedule(item);
    }
    if (mounted) {
      SnackbarHelper.show(context, l10n.itemAdded);
      Navigator.of(context).pop();
    }
  }

  static String _formatDate(DateTime d) {
    final y = d.year.toString().padLeft(4, '0');
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '$y-$m-$day';
  }

  Future<void> _reschedule(InventoryItem item) async {
    final enabled = ref.read(notificationsEnabledProvider);
    final expiry = parseExpiryDate(item.expiryDate);
    if (!enabled || expiry == null) {
      await ref.read(notificationServiceProvider).cancelForItem(item.id);
      return;
    }
    final l10n = AppLocalizations.of(context);
    await ref
        .read(notificationServiceProvider)
        .scheduleExpiryReminders(
          itemId: item.id,
          expiryDate: expiry,
          oneDayBeforeTitle: l10n.expiryReminderOneDayBefore,
          oneDayBeforeBody: l10n.expiryReminderOneDayBeforeBody(
            widget.product.name,
          ),
          expiryDayTitle: l10n.expiryReminderToday,
          expiryDayBody: l10n.expiryReminderTodayBody(widget.product.name),
        );
  }

  String _unitLabel(AppLocalizations l10n, String u) => switch (u) {
    'pieces' => l10n.pieces,
    'g' => l10n.grams,
    'kg' => l10n.kilograms,
    'ml' => l10n.milliliters,
    'L' => l10n.liters,
    _ => u,
  };

  String _locationLabel(AppLocalizations l10n, String l) => switch (l) {
    'pantry' => l10n.pantry,
    'fridge' => l10n.fridge,
    'freezer' => l10n.freezer,
    _ => l,
  };
}
