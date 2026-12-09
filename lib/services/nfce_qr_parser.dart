/// Parses NFC-e QR Code URLs (v1 chNFe=, v2/v3 p=chave|..., NT 2025.001) and
/// validates the 44-digit access key (model 65, UF, mod-11 check digit).
/// The full URL is transient: never logged or stored, since it can carry the
/// consumer's CPF.
library;

import 'package:pantry_app/services/nfce_uf_registry.dart';

/// Data extracted from an NFC-e QR Code URL.
class NfceQrData {
  /// Creates the parsed data.
  const NfceQrData({
    required this.chave,
    required this.uf,
    required this.qrUrl,
    required this.qrVersion,
  });

  /// The 44-digit access key (validated, including the mod-11 check digit).
  final String chave;

  /// Issuing UF sigla (e.g. 'SP').
  final String uf;

  /// The full QR URL. Transient only: never persisted or logged in full (it
  /// can carry the consumer's CPF in `cDest`/`idDest`).
  final String qrUrl;

  /// QR Code version: 1 (`chNFe=`/`nVersao=100`), 2 or 3 (`p=chave|versao|...`).
  final int qrVersion;
}

/// Parses and validates an NFC-e QR Code URL (versions 1, 2 and 3 — v3 from
/// NT 2025.001). Returns null when [raw] is not an NFC-e QR Code (e.g. a Pix
/// payment QR).
NfceQrData? parseNfceQrCode(String raw) {
  final url = raw.trim();
  if (!url.startsWith('http://') && !url.startsWith('https://')) return null;
  final uri = Uri.tryParse(url);
  if (uri == null) return null;

  String? chave;
  var version = 1;
  final p = uri.queryParameters['p'];
  if (p != null) {
    // v2/v3: ?p=<chave>|<versao>|<tpAmb>|<dia>|<vNF>|...
    final parts = p.split('|');
    if (parts.length < 2) return null;
    chave = parts[0];
    version = int.tryParse(parts[1]) ?? 0;
    if (version != 2 && version != 3) return null;
  } else {
    // v1: ?chNFe=<chave>&nVersao=100&...
    final chNFe = uri.queryParameters['chNFe'];
    if (chNFe == null) return null;
    chave = chNFe;
    final nVersao = int.tryParse(uri.queryParameters['nVersao'] ?? '');
    if (nVersao != null && nVersao >= 200) return null; // not a v1 NFC-e URL
  }

  if (!isValidChaveAcesso(chave)) return null;
  final uf = ufFromChave(chave);
  if (uf == null) return null;
  return NfceQrData(chave: chave, uf: uf, qrUrl: url, qrVersion: version);
}

/// Validates a 44-digit NFC-e access key: numeric, model 65 (positions
/// 21–22), known UF code and correct mod-11 check digit (last digit).
bool isValidChaveAcesso(String chave) {
  if (!RegExp(r'^\d{44}$').hasMatch(chave)) return false;
  if (chave.substring(20, 22) != '65') return false; // modelo 65 = NFC-e
  final cUf = int.tryParse(chave.substring(0, 2));
  if (cUf == null || !ibgeToUf.containsKey(cUf)) return false;
  var sum = 0;
  var weight = 2;
  for (var i = 42; i >= 0; i--) {
    sum += int.parse(chave[i]) * weight;
    weight = weight == 9 ? 2 : weight + 1;
  }
  final remainder = sum % 11;
  final dv = remainder == 0 || remainder == 1 ? 0 : 11 - remainder;
  return dv == int.parse(chave[43]);
}
