/// Barcode / NFC-e scanner: routes barcodes to the product lookup and NFC-e QR
/// codes to the receipt review flow; records scan history.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:pantry_app/l10n/app_localizations.dart';
import 'package:pantry_app/providers/connectivity_provider.dart';
import 'package:pantry_app/providers/database_provider.dart';
import 'package:pantry_app/providers/off_provider.dart';
import 'package:pantry_app/providers/receipt_provider.dart';
import 'package:pantry_app/providers/scan_history_provider.dart';
import 'package:pantry_app/screens/add_product_screen.dart';
import 'package:pantry_app/screens/product_detail_screen.dart';
import 'package:pantry_app/screens/receipt_review_screen.dart';
import 'package:pantry_app/services/nfce_qr_parser.dart';
import 'package:pantry_app/utils/snackbar_helper.dart';

/// What the scanner is looking for.
enum ScanMode {
  /// Product barcodes (EAN/UPC).
  barcode,

  /// NFC-e fiscal receipt QR Codes.
  receipt,
}

/// Full-screen barcode scanner. On a successful scan it looks the product
/// up (cache first, then OFF when online) and opens its detail screen.
class ScannerScreen extends ConsumerStatefulWidget {
  /// Creates the scanner screen.
  const ScannerScreen({super.key});

  @override
  ConsumerState<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends ConsumerState<ScannerScreen> {
  MobileScannerController? _controller;
  bool _handling = false;
  ScanMode _mode = ScanMode.barcode;

  @override
  void initState() {
    super.initState();
    _controller = MobileScannerController();
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final history = ref.watch(scanHistoryProvider).value ?? [];
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.scanProduct),
        actions: [
          IconButton(
            icon: const Icon(Icons.flash_on),
            onPressed: () => _controller?.toggleTorch(),
          ),
          IconButton(
            icon: const Icon(Icons.flip_camera_ios),
            onPressed: () => _controller?.switchCamera(),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: SegmentedButton<ScanMode>(
              segments: [
                ButtonSegment(
                  value: ScanMode.barcode,
                  label: Text(l10n.scanModeBarcode),
                  icon: const Icon(Icons.qr_code_scanner),
                ),
                ButtonSegment(
                  value: ScanMode.receipt,
                  label: Text(l10n.scanModeReceipt),
                  icon: const Icon(Icons.receipt_long_outlined),
                ),
              ],
              selected: <ScanMode>{_mode},
              onSelectionChanged: (selection) =>
                  setState(() => _mode = selection.first),
            ),
          ),
          Expanded(
            flex: 3,
            child: Stack(
              children: [
                MobileScanner(controller: _controller, onDetect: _onDetect),
                Center(
                  child: Container(
                    width: 250,
                    height: 150,
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: Theme.of(context).colorScheme.primary,
                        width: 3,
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                Positioned(
                  bottom: 16,
                  left: 0,
                  right: 0,
                  child: Text(
                    _mode == ScanMode.receipt
                        ? l10n.scanReceiptHint
                        : l10n.scanHint,
                    textAlign: TextAlign.center,
                    style: Theme.of(
                      context,
                    ).textTheme.bodyMedium?.copyWith(color: Colors.white),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            flex: 2,
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.edit_note),
                  title: Text(l10n.manualEntry),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const AddProductScreen(),
                    ),
                  ),
                ),
                if (history.isNotEmpty) ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        l10n.recentScans,
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                    ),
                  ),
                  Expanded(
                    child: ListView.builder(
                      itemCount: history.length,
                      itemBuilder: (context, index) => ListTile(
                        leading: const Icon(Icons.history),
                        title: Text(history[index].barcode),
                        onTap: () => _lookup(history[index].barcode),
                      ),
                    ),
                  ),
                ] else
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(l10n.noRecentScans),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _onDetect(BarcodeCapture capture) async {
    if (_handling) return;
    final raw = capture.barcodes.firstOrNull?.rawValue;
    if (raw == null || raw.isEmpty) return;
    _handling = true;
    try {
      if (_mode == ScanMode.receipt) {
        await _onReceiptQr(capture, raw);
      } else {
        await recordScan(ref, raw);
        await _lookup(raw);
      }
    } finally {
      _handling = false;
    }
  }

  /// Handles a scanned QR Code in receipt mode. The QR URL is never recorded
  /// in scan_history and never logged — it can carry the consumer's CPF.
  Future<void> _onReceiptQr(BarcodeCapture capture, String raw) async {
    final l10n = AppLocalizations.of(context);
    final barcode = capture.barcodes.firstOrNull;
    if (barcode?.format != BarcodeFormat.qrCode) return;
    final qr = parseNfceQrCode(raw);
    if (qr == null) {
      if (mounted) SnackbarHelper.showError(context, l10n.notAReceiptQr);
      return;
    }
    final online = await ref.read(isOnlineProvider.future);
    if (!online && mounted) {
      SnackbarHelper.show(context, l10n.receiptQueuedOffline);
    } else if (mounted) {
      SnackbarHelper.show(context, l10n.fetchingReceipt);
    }
    final db = await ref.read(databaseProvider.future);
    final receipt = await ref
        .read(receiptImportServiceProvider)
        .fetchAndStore(db, qrRaw: raw, online: online);
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ReceiptReviewScreen(chave: receipt.chaveAcesso),
      ),
    );
  }

  Future<void> _lookup(String barcode) async {
    final l10n = AppLocalizations.of(context);
    final online = await ref.read(isOnlineProvider.future);
    if (!online) {
      if (mounted) SnackbarHelper.show(context, l10n.offline);
    }
    final product = await ref
        .read(productRepositoryProvider)
        .getProduct(barcode, online: online);
    if (!mounted) return;
    if (product == null) {
      SnackbarHelper.showError(context, l10n.productNotFound);
      return;
    }
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ProductDetailScreen.fromProduct(product: product),
      ),
    );
  }
}
