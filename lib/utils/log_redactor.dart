/// Redaction of secrets and PII from log lines.
///
/// Every message, error and stack trace passes through [redact] before it is
/// stored in the in-memory buffer or written to the log file, so credentials
/// and personal data never reach disk (AGENTS.md rule 6).
library;

/// Placeholder inserted in place of redacted content.
const String redactedPlaceholder = '[REDACTED]';

// Order matters: longer/more specific patterns run first so a 16-digit card
// number is not partially matched as a phone number, for example.
final RegExp _cardPattern = RegExp(r'\b(?:\d{4}[ -]?){3}\d{4}\b');
final RegExp _nfeAccessKeyPattern = RegExp(r'\b\d{44}\b');
final RegExp _cnpjPattern = RegExp(r'\b\d{2}\.?\d{3}\.?\d{3}/?\d{4}-?\d{2}\b');
final RegExp _cpfPattern = RegExp(r'\b\d{3}\.?\d{3}\.?\d{3}-?\d{2}\b');
final RegExp _cepPattern = RegExp(r'\b\d{5}-?\d{3}\b');

// Brazilian phones need parentheses or a separator after the area code so a
// plain 13-digit EAN barcode is never mistaken for a phone number.
final RegExp _phonePattern = RegExp(
  r'\(\d{2}\)\s?\d{4,5}-?\d{4}|\b\d{2}[ -]\d{4,5}-?\d{4}\b',
);

final RegExp _emailPattern = RegExp(
  r'[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}',
);

final RegExp _secretAssignmentPattern = RegExp(
  r'\b(password|passwd|pwd|token|secret|api[_-]?key|access[_-]?key|authorization|cookie|dsn|client[_-]?secret)\b\s*[=:]\s*\S+',
  caseSensitive: false,
);

final RegExp _bearerPattern = RegExp(
  r'\bbearer\s+[-A-Za-z0-9._~+/=]+',
  caseSensitive: false,
);

// Authorization headers carry a scheme plus the credential ("Basic xyz").
final RegExp _authHeaderPattern = RegExp(
  r'\b(authorization|proxy-authorization)\s*[=:]\s*(basic|bearer|digest)\s+\S+',
  caseSensitive: false,
);

// Absolute paths from the build machine must not leak into stack traces.
final RegExp _homePathPattern = RegExp(r'(/home|/Users)/[^\s/\\]+');
final RegExp _windowsUserPathPattern = RegExp(r'[A-Za-z]:\\Users\\[^\s/\\]+');

/// Replaces emails, CPF/CNPJ, phones, card numbers, CEP, NFC-e access keys,
/// `key=value` secrets, `Bearer` tokens and build-machine paths in [input]
/// with [redactedPlaceholder]. Barcodes (EAN-8/13) are intentionally kept:
/// they identify products, not people.
String redact(String input) {
  var out = input;
  out = out.replaceAll(_cardPattern, redactedPlaceholder);
  out = out.replaceAll(_nfeAccessKeyPattern, redactedPlaceholder);
  out = out.replaceAll(_cnpjPattern, redactedPlaceholder);
  out = out.replaceAll(_cpfPattern, redactedPlaceholder);
  out = out.replaceAll(_phonePattern, redactedPlaceholder);
  out = out.replaceAll(_cepPattern, redactedPlaceholder);
  out = out.replaceAll(_emailPattern, redactedPlaceholder);
  out = out.replaceAllMapped(
    _authHeaderPattern,
    (match) => '${match.group(1)}=$redactedPlaceholder',
  );
  out = out.replaceAllMapped(
    _secretAssignmentPattern,
    (match) => '${match.group(1)}=$redactedPlaceholder',
  );
  out = out.replaceAllMapped(
    _bearerPattern,
    (match) => 'Bearer $redactedPlaceholder',
  );
  out = out.replaceAllMapped(_homePathPattern, (match) => '~');
  out = out.replaceAllMapped(_windowsUserPathPattern, (match) => '~');
  return out;
}

/// Truncates [input] to at most [maxLength] characters, appending an ellipsis
/// marker when truncation happened.
String truncate(String input, int maxLength) {
  if (input.length <= maxLength) return input;
  return '${input.substring(0, maxLength)}…[truncated]';
}

/// Redacts a stack trace and keeps at most [maxLines] lines.
String redactStackTrace(String stackTrace, {int maxLines = 30}) {
  final lines = redact(stackTrace).split('\n');
  final kept = lines.length <= maxLines ? lines : lines.sublist(0, maxLines);
  final out = kept.join('\n');
  return lines.length <= maxLines
      ? out
      : '$out\n…[truncated ${lines.length - maxLines} stack lines]';
}
