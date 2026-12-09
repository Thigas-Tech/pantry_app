/// Unit tests for the NFC-e QR Code parser: v1/v2/v3 formats, UF derivation and
/// mod-11 check-digit validation.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:pantry_app/services/nfce_qr_parser.dart';

// Valid 44-digit key (UF 35=SP, model 65, mod-11 check digit = 0).
const chave = '35260612345678000195650000000001231123456780';

void main() {
  group('parseNfceQrCode', () {
    test('parses a v1 URL (chNFe + nVersao=100)', () {
      final qr = parseNfceQrCode(
        'https://www.nfce.fazenda.sp.gov.br/NFCE-COM.aspx?chNFe=$chave'
        '&nVersao=100&tpAmb=1&cDest=12345678909&vNF=35.73',
      );
      expect(qr, isNotNull);
      expect(qr!.chave, chave);
      expect(qr.uf, 'SP');
      expect(qr.qrVersion, 1);
    });

    test('parses a v2 URL (p=chave|2|...)', () {
      final qr = parseNfceQrCode(
        'https://dfe-portal.svrs.rs.gov.br/NFCe/NFCeConsultaPublica.aspx'
        '?p=$chave|2|1|08|vNF=35.73|vICMS=0|digVal=abc|cIdToken=000001'
        '&cHashQRCode=xyz',
      );
      expect(qr, isNotNull);
      expect(qr!.chave, chave);
      expect(qr.qrVersion, 2);
    });

    test('parses a v3 URL (p=chave|3|..., NT 2025.001)', () {
      final qr = parseNfceQrCode(
        'https://dfe-portal.svrs.rs.gov.br/NFCe/NFCeConsultaPublica.aspx'
        '?p=$chave|3|1|08|35.73|0|abc|000001|12345678909|sig',
      );
      expect(qr, isNotNull);
      expect(qr!.qrVersion, 3);
    });

    test('rejects non-NFC-e QRs (Pix payment)', () {
      expect(
        parseNfceQrCode('https://pix.example.com/cob?txid=abc123'),
        isNull,
      );
      expect(parseNfceQrCode('not a url'), isNull);
      expect(parseNfceQrCode('7891234567890'), isNull);
    });

    test('rejects a bad check digit', () {
      final bad = '${chave.substring(0, 43)}1';
      expect(
        parseNfceQrCode('https://x.example/?p=$bad|2|1|08|1|0|d|t|h'),
        isNull,
      );
    });

    test('rejects non-65 model and unknown UF', () {
      // model 55 (NF-e) at positions 21-22
      const nf55 = '35260612345678000195550000000123123456789';
      expect(
        parseNfceQrCode('https://x.example/?chNFe=$nf55&nVersao=100'),
        isNull,
      );
      const uf99 = '99260612345678000195650000000123123456780';
      expect(
        parseNfceQrCode('https://x.example/?chNFe=$uf99&nVersao=100'),
        isNull,
      );
    });
  });

  group('isValidChaveAcesso', () {
    test('accepts the fixture key', () {
      expect(isValidChaveAcesso(chave), isTrue);
    });

    test('rejects wrong length and non-digits', () {
      expect(isValidChaveAcesso('123'), isFalse);
      expect(isValidChaveAcesso('a' * 44), isFalse);
    });
  });
}
