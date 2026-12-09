/// Unit tests for the log redactor: CPF/CNPJ/email/phone/card/CEP and token
/// patterns never reach the logs.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:pantry_app/utils/log_redactor.dart';

void main() {
  group('redact', () {
    test('redacts CPF, CNPJ, email, phone, card and CEP', () {
      const input =
          'cpf 123.456.789-09, cnpj 12.345.678/0001-90, '
          'mail a.b@example.com, phone (11) 91234-5678, '
          'card 1234 5678 9012 3456, cep 01310-100';
      final out = redact(input);
      expect(out, isNot(contains('123.456.789-09')));
      expect(out, isNot(contains('12.345.678/0001-90')));
      expect(out, isNot(contains('a.b@example.com')));
      expect(out, isNot(contains('(11) 91234-5678')));
      expect(out, isNot(contains('1234 5678 9012 3456')));
      expect(out, isNot(contains('01310-100')));
      expect(out, contains(redactedPlaceholder));
    });

    test('redacts bare 11-digit CPF and 16-digit card', () {
      final out = redact('docs 12345678901 and 1234567890123456');
      expect(out, isNot(contains('12345678901')));
      expect(out, isNot(contains('1234567890123456')));
    });

    test('redacts key=value secrets, bearer tokens and DSNs', () {
      const input =
          'password=hunter2, token: "abc123", api_key=AIza123, '
          'Authorization: Basic dXNlcjpwYXNz, Bearer eyJhbGciOiJIUzI1NiJ9, '
          'dsn=https://public@sentry.io/1';
      final out = redact(input);
      expect(out, isNot(contains('hunter2')));
      expect(out, isNot(contains('abc123')));
      expect(out, isNot(contains('AIza123')));
      expect(out, isNot(contains('dXNlcjpwYXNz')));
      expect(out, isNot(contains('eyJhbGciOiJIUzI1NiJ9')));
      expect(out, isNot(contains('public@sentry.io')));
      // Key names are kept for context, values are gone.
      expect(out, contains('password=$redactedPlaceholder'));
      expect(out, contains('Bearer $redactedPlaceholder'));
    });

    test('redacts a 44-digit NFC-e access key', () {
      const key = '35200112345678000190550010000000011234567890';
      expect(redact('chave $key'), isNot(contains(key)));
    });

    test('keeps EAN barcodes intact (they identify products, not people)', () {
      expect(redact('barcode 7891234567890 ok'), contains('7891234567890'));
      expect(redact('barcode 7891234 ok'), contains('7891234'));
    });

    test('strips build-machine home paths from stack traces', () {
      final out = redact(
        'at f (file:///home/thiago/Projects/pantry_app/lib/a.dart:1:2)',
      );
      expect(out, isNot(contains('thiago')));
      expect(out, contains('~/Projects/pantry_app/lib/a.dart'));
      final win = redact(r'at f (file:///C:\Users\dev\app\lib\a.dart:1:2)');
      expect(win, isNot(contains('dev')));
    });

    test('leaves ordinary messages unchanged', () {
      const input = 'OFF lookup for 7891234567890 returned 404';
      expect(redact(input), input);
    });
  });

  group('truncate', () {
    test('returns short input unchanged', () {
      expect(truncate('abc', 10), 'abc');
    });

    test('truncates long input with a marker', () {
      final out = truncate('a' * 100, 10);
      expect(out.length, lessThan(100));
      expect(out, contains('[truncated]'));
    });
  });

  group('redactStackTrace', () {
    test('redacts PII and limits the number of lines', () {
      final stack = List.generate(
        50,
        (i) => '#$i f (file:///home/dev/app/lib/m.dart:$i) email u$i@x.com',
      ).join('\n');
      final out = redactStackTrace(stack, maxLines: 10);
      expect(out.split('\n').where((l) => l.startsWith('#')).length, 10);
      expect(out, isNot(contains('u0@x.com')));
      expect(out, isNot(contains('/home/dev')));
      expect(out, contains('[truncated'));
    });
  });
}
