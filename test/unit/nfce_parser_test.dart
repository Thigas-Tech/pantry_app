/// Unit tests for the NFC-e XML parser using the fixture in test/fixtures.
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pantry_app/services/nfce_parser.dart';

void main() {
  test('parses the NFC-e XML fixture (items, store, total, date)', () {
    final xml = File('test/fixtures/nfce_exemplo.xml').readAsStringSync();
    final parsed = parseNfceXml(xml);

    expect(parsed.authorized, isTrue);
    expect(parsed.storeCnpj, '12345678000195');
    expect(parsed.storeName, 'Super Exemplo');
    expect(parsed.total, 35.73);
    expect(parsed.emittedAtMillis, isNotNull);
    expect(parsed.items, hasLength(2));

    final arroz = parsed.items[0];
    expect(arroz.cprod, '1001');
    expect(arroz.cean, '7891234567890');
    expect(arroz.description, 'ARROZ TIPO 1 5KG');
    expect(arroz.quantity, 1);
    expect(arroz.unitPrice, 25.90);
    expect(arroz.totalPrice, 25.90);

    final banana = parsed.items[1];
    expect(banana.cean, 'SEM GTIN');
    expect(banana.quantity, closeTo(1.23, 0.001));
    expect(banana.unit, 'KG');
  });

  test('parseDanfeHtml throws on unrecognized layout', () {
    expect(
      () => parseDanfeHtml('<html><body>no tables here</body></html>'),
      throwsFormatException,
    );
  });

  test('parseDanfeHtml parses a DANFE-like items table', () {
    const html = '''
      <html><body>
      <table>
        <tr><th>Código</th><th>EAN</th><th>Descrição</th><th>Qtde</th>
            <th>Un</th><th>Vl Unit</th><th>Vl Total</th></tr>
        <tr><td>1001</td><td>7891234567890</td><td>ARROZ TIPO 1 5KG</td>
            <td>1.0000</td><td>UN</td><td>25.90</td><td>25.90</td></tr>
      </table>
      </body></html>
    ''';
    final parsed = parseDanfeHtml(html);
    expect(parsed.items, hasLength(1));
    expect(parsed.items.single.cprod, '1001');
    expect(parsed.items.single.description, 'ARROZ TIPO 1 5KG');
    expect(parsed.items.single.unitPrice, 25.90);
  });
}
