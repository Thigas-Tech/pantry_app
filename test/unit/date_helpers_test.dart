/// Unit tests for the expiry-date helpers.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:pantry_app/utils/date_helpers.dart';

void main() {
  group('parseExpiryDate', () {
    test('parses valid ISO date', () {
      final d = parseExpiryDate('2030-05-17');
      expect(d, DateTime(2030, 5, 17));
    });

    test('returns null for null, empty or malformed', () {
      expect(parseExpiryDate(null), isNull);
      expect(parseExpiryDate(''), isNull);
      expect(parseExpiryDate('not-a-date'), isNull);
    });
  });

  group('isExpired / isExpiringSoon', () {
    test('yesterday is expired', () {
      final yesterday = DateTime.now().subtract(const Duration(days: 1));
      final d = DateTime(yesterday.year, yesterday.month, yesterday.day);
      expect(isExpired(d), isTrue);
      expect(isExpiringSoon(d), isFalse);
    });

    test('tomorrow is expiring soon but not expired', () {
      final tomorrow = DateTime.now().add(const Duration(days: 1));
      final d = DateTime(tomorrow.year, tomorrow.month, tomorrow.day);
      expect(isExpired(d), isFalse);
      expect(isExpiringSoon(d), isTrue);
    });

    test('far future is neither', () {
      final future = DateTime.now().add(const Duration(days: 30));
      final d = DateTime(future.year, future.month, future.day);
      expect(isExpired(d), isFalse);
      expect(isExpiringSoon(d), isFalse);
    });

    test('null date is neither', () {
      expect(isExpired(null), isFalse);
      expect(isExpiringSoon(null), isFalse);
    });
  });
}
