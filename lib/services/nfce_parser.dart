/// Parses the NFC-e XML (package:xml) into receipt, items and store — ignoring
/// dest/CPF — plus a best-effort parser for the DANFE HTML consulta page.
library;

import 'package:xml/xml.dart';

/// One parsed receipt line item (`det/prod`).
class ParsedReceiptItem {
  /// Creates a parsed item.
  const ParsedReceiptItem({
    required this.cprod,
    required this.description,
    required this.quantity,
    this.cean,
    this.unit,
    this.unitPrice,
    this.totalPrice,
  });

  /// Store-internal code (`cProd`).
  final String cprod;

  /// Description (`xProd`).
  final String description;

  /// Quantity (`qCom`).
  final double quantity;

  /// Barcode (`cEAN`); 'SEM GTIN' means the item has none.
  final String? cean;

  /// Unit (`uCom`).
  final String? unit;

  /// Unit price (`vUnCom`).
  final double? unitPrice;

  /// Line total (`vProd`).
  final double? totalPrice;
}

/// A parsed NFC-e receipt (from XML or the DANFE HTML page).
class ParsedReceipt {
  /// Creates a parsed receipt.
  const ParsedReceipt({
    required this.items,
    this.storeCnpj,
    this.storeName,
    this.emittedAtMillis,
    this.total,
    this.authorized = true,
  });

  /// Line items.
  final List<ParsedReceiptItem> items;

  /// Store CNPJ (`emit/CNPJ`).
  final String? storeCnpj;

  /// Store name (`emit/xFant` or `xNome`).
  final String? storeName;

  /// Emission timestamp (epoch ms).
  final int? emittedAtMillis;

  /// Invoice total (`vNF`).
  final double? total;

  /// False when the note is cancelled/denied (protNFe cStat != 100).
  final bool authorized;
}

double? _num(String? raw) {
  if (raw == null || raw.isEmpty) return null;
  return double.tryParse(raw.replaceAll(',', '.'));
}

/// Parses a full NFC-e XML document.
///
/// The consumer's `dest/CPF` element is deliberately never read (LGPD).
ParsedReceipt parseNfceXml(String xml) {
  final doc = XmlDocument.parse(xml);
  final infProt = doc.findAllElements('infProt').firstOrNull;
  final cStat = infProt?.findElements('cStat').firstOrNull?.innerText;
  final authorized = cStat == null || cStat == '100';

  final emit = doc.findAllElements('emit').firstOrNull;
  final storeCnpj = emit?.findElements('CNPJ').firstOrNull?.innerText;
  final xFant = emit?.findElements('xFant').firstOrNull?.innerText.trim();
  final storeName = (xFant != null && xFant.isNotEmpty)
      ? xFant
      : emit?.findElements('xNome').firstOrNull?.innerText.trim();

  final dhEmi = doc.findAllElements('dhEmi').firstOrNull?.innerText;
  final emittedAt = dhEmi == null
      ? null
      : DateTime.tryParse(dhEmi)?.millisecondsSinceEpoch;

  final vNf = doc
      .findAllElements('ICMSTot')
      .firstOrNull
      ?.findElements('vNF')
      .firstOrNull
      ?.innerText;

  final items = [
    for (final det in doc.findAllElements('det'))
      () {
        final prod = det.findElements('prod').firstOrNull;
        if (prod == null) return null;
        final cprod = prod.findElements('cProd').firstOrNull?.innerText.trim();
        final xProd = prod.findElements('xProd').firstOrNull?.innerText.trim();
        if (cprod == null || cprod.isEmpty || xProd == null || xProd.isEmpty) {
          return null;
        }
        return ParsedReceiptItem(
          cprod: cprod,
          description: xProd,
          quantity: _num(prod.findElements('qCom').firstOrNull?.innerText) ?? 1,
          cean: () {
            final cean = prod
                .findElements('cEAN')
                .firstOrNull
                ?.innerText
                .trim();
            return (cean == null || cean.isEmpty) ? null : cean;
          }(),
          unit: prod.findElements('uCom').firstOrNull?.innerText.trim(),
          unitPrice: _num(prod.findElements('vUnCom').firstOrNull?.innerText),
          totalPrice: _num(prod.findElements('vProd').firstOrNull?.innerText),
        );
      }(),
  ].whereType<ParsedReceiptItem>().toList();

  return ParsedReceipt(
    items: items,
    storeCnpj: storeCnpj,
    storeName: storeName,
    emittedAtMillis: emittedAt,
    total: _num(vNf),
    authorized: authorized,
  );
}

/// Best-effort parser for the DANFE HTML consulta page.
///
/// The official public consulta returns HTML, not XML. Layouts differ per
/// state, so this looks for the items table by its header labels and maps
/// columns by name; when nothing matches it throws [FormatException] and the
/// caller surfaces the "paste the XML" fallback.
ParsedReceipt parseDanfeHtml(String html) {
  final tables = RegExp(
    '<table[^>]*>(.*?)</table>',
    caseSensitive: false,
    dotAll: true,
  ).allMatches(html);
  for (final table in tables) {
    final header = table.group(1)!;
    if (!header.toLowerCase().contains('descri')) continue;
    final columns = _headerColumns(header);
    if (!columns.contains('cprod') || !columns.contains('xprod')) continue;
    final rows = RegExp(
      '<tr[^>]*>(.*?)</tr>',
      caseSensitive: false,
      dotAll: true,
    ).allMatches(header).toList();
    final items = <ParsedReceiptItem>[];
    // Skip the header row itself (first <tr> of the table).
    for (final row in rows.skip(1)) {
      final cells = _rowCells(row.group(1)!);
      if (cells.length < columns.length) continue;
      final byColumn = <String, String>{};
      for (var i = 0; i < columns.length && i < cells.length; i++) {
        byColumn[columns[i]] = cells[i];
      }
      final cprod = byColumn['cprod'] ?? '';
      final xProd = byColumn['xprod'] ?? '';
      if (cprod.isEmpty || xProd.isEmpty) continue;
      items.add(
        ParsedReceiptItem(
          cprod: cprod,
          description: xProd,
          quantity: _num(byColumn['qcom']) ?? 1,
          cean: (byColumn['cean'] ?? '').isEmpty ? null : byColumn['cean'],
          unit: (byColumn['ucom'] ?? '').isEmpty ? null : byColumn['ucom'],
          unitPrice: _num(byColumn['vuncom']),
          totalPrice: _num(byColumn['vprod']),
        ),
      );
    }
    if (items.isNotEmpty) return ParsedReceipt(items: items);
  }
  throw const FormatException('DANFE HTML layout not recognized');
}

List<String> _headerColumns(String tableHtml) {
  final headerRow = RegExp(
    '<tr[^>]*>(.*?)</tr>',
    caseSensitive: false,
    dotAll: true,
  ).allMatches(tableHtml);
  const known = [
    'cprod',
    'cean',
    'xprod',
    'ncm',
    'qcom',
    'ucom',
    'vuncom',
    'vprod',
  ];
  // DANFE consulta pages use Portuguese column headers.
  const ptAliases = {
    'codigo': 'cprod',
    'cod': 'cprod',
    'ean': 'cean',
    'gtin': 'cean',
    'descricao': 'xprod',
    'produto': 'xprod',
    'qtde': 'qcom',
    'qtd': 'qcom',
    'quantidade': 'qcom',
    'un': 'ucom',
    'unidade': 'ucom',
    'vl unit': 'vuncom',
    'vl un': 'vuncom',
    'valor unit': 'vuncom',
    'vl total': 'vprod',
    'valor total': 'vprod',
  };
  for (final row in headerRow) {
    final cells = _rowCells(row.group(1)!);
    final mapped = cells
        .map((c) => _deaccent(c.toLowerCase()))
        .map(
          (c) =>
              ptAliases[c] ??
              known.where((k) => c.contains(k)).firstOrNull ??
              c,
        )
        .toList();
    if (mapped.any(known.contains)) return mapped;
  }
  return const [];
}

String _deaccent(String s) => s
    .replaceAll(RegExp('[áàâãä]'), 'a')
    .replaceAll(RegExp('[éèêë]'), 'e')
    .replaceAll(RegExp('[íìíîï]'), 'i')
    .replaceAll(RegExp('[óòôõö]'), 'o')
    .replaceAll(RegExp('[úùûü]'), 'u')
    .replaceAll('ç', 'c');

List<String> _rowCells(String rowHtml) => RegExp(
  '<t[dh][^>]*>(.*?)</t[dh]>',
  caseSensitive: false,
  dotAll: true,
).allMatches(rowHtml).map((m) => _stripTags(m.group(1)!)).toList();

String _stripTags(String html) => html
    .replaceAll(RegExp('<[^>]+>'), ' ')
    .replaceAll(RegExp('&nbsp;?', caseSensitive: false), ' ')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();
