/// Expiry-date helpers: ISO-8601 parsing and expired / expiring-soon
/// classification used by the home screen chips.
library;

/// Parses an ISO-8601 date string (yyyy-MM-dd) into a [DateTime] at midnight
/// local time, or null when the string is empty or malformed.
DateTime? parseExpiryDate(String? raw) {
  if (raw == null || raw.isEmpty) return null;
  final parsed = DateTime.tryParse(raw);
  if (parsed == null) return null;
  return DateTime(parsed.year, parsed.month, parsed.day);
}

/// Whether [date] is before today (i.e. the item is expired).
bool isExpired(DateTime? date) {
  if (date == null) return false;
  final today = _today();
  return date.isBefore(today);
}

/// Whether [date] falls within the next [days] days (and is not expired).
bool isExpiringSoon(DateTime? date, {int days = 3}) {
  if (date == null) return false;
  final today = _today();
  if (date.isBefore(today)) return false;
  return date.isBefore(today.add(Duration(days: days + 1)));
}

DateTime _today() {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day);
}
