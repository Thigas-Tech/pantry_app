/// HTTP client for the per-UF SEFAZ NFC-e public consulta: fetches by the full
/// QR URL (chave-only consulta often requires a CAPTCHA), with gzip, timeouts
/// and captcha/404/503 classification; injectable http.Client for tests.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:pantry_app/services/nfce_uf_registry.dart';
import 'package:pantry_app/utils/logger.dart';

/// Why a receipt fetch failed.
enum NfceFetchError {
  /// Network/timeout/other transport problem — safe to retry later.
  network,

  /// The portal answered 404 — the note is not available (older than the
  /// ~180-day full window, or wrong key).
  notFound,

  /// The portal is down (503) — safe to retry later.
  unavailable,

  /// The portal demands a CAPTCHA (chave-only consulta on some states) or
  /// returned an unparseable page.
  blocked,
}

/// Fetch failure. Never carries the access key or the QR URL.
class NfceFetchException implements Exception {
  /// Creates the exception.
  const NfceFetchException(this.kind, {this.statusCode});

  /// The failure kind.
  final NfceFetchError kind;

  /// HTTP status when available.
  final int? statusCode;

  @override
  String toString() => 'NfceFetchException(${kind.name}, $statusCode)';
}

/// Downloads NFC-e consulta pages from the state SEFAZ portals.
///
/// Preferred path: [fetchQrUrl] re-sends the full QR URL (same portal, no
/// CAPTCHA). Fallback: [fetchByChave] builds a chave-only URL from
/// [consultaUrlForChave] — some portals answer that with a CAPTCHA, reported
/// as [NfceFetchError.blocked]. The access key is only ever logged masked.
class NfceClient {
  /// Creates the client with an optional injected [http.Client] for tests.
  NfceClient({http.Client? client}) : _client = client ?? http.Client();

  /// Request timeout for the public portals.
  static const Duration timeout = Duration(seconds: 20);

  final http.Client _client;

  /// Fetches the public consulta page for a full QR Code URL.
  Future<String> fetchQrUrl(String qrUrl) async {
    final uri = Uri.tryParse(qrUrl);
    if (uri == null) throw const NfceFetchException(NfceFetchError.blocked);
    return _get(uri, maskedLog: qrUrl.split('?').first);
  }

  /// Fetches the public consulta page by access key (chave-only fallback).
  Future<String> fetchByChave(String chave) async {
    final uf = ufFromChave(chave);
    if (uf == null) throw const NfceFetchException(NfceFetchError.blocked);
    return _get(Uri.parse(consultaUrlForChave(uf, chave)), maskedLog: uf);
  }

  Future<String> _get(Uri uri, {required String maskedLog}) async {
    http.Response response;
    try {
      response = await _client.get(uri).timeout(timeout);
    } on TimeoutException {
      throw const NfceFetchException(NfceFetchError.network);
    } on SocketException {
      throw const NfceFetchException(NfceFetchError.network);
    } on Exception {
      throw const NfceFetchException(NfceFetchError.network);
    }
    logInfo('NFC-e consulta $maskedLog -> ${response.statusCode}', tag: 'nfce');
    if (response.statusCode == 404) {
      throw const NfceFetchException(NfceFetchError.notFound, statusCode: 404);
    }
    if (response.statusCode == 503) {
      throw const NfceFetchException(
        NfceFetchError.unavailable,
        statusCode: 503,
      );
    }
    if (response.statusCode != 200) {
      throw NfceFetchException(
        NfceFetchError.network,
        statusCode: response.statusCode,
      );
    }
    final body = _decodeBody(response);
    final lower = body.toLowerCase();
    if (lower.contains('captcha') || lower.contains('código da imagem')) {
      throw const NfceFetchException(NfceFetchError.blocked);
    }
    return body;
  }

  String _decodeBody(http.Response response) {
    final encoding = response.headers['content-encoding'];
    if (encoding == 'gzip') {
      return utf8.decode(gzip.decode(response.bodyBytes));
    }
    return response.body;
  }
}
