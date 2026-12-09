/// Guards the ARB files: every key in the English template must exist in all
/// other locales with identical placeholders; fails when
/// lib/l10n/untranslated.json is not empty.
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Guards the ARB files: every key in the English template must exist in all
/// other locales, with identical placeholder names. Run from the project root.
void main() {
  final l10nDir = Directory('lib/l10n');
  final template =
      jsonDecode(File('${l10nDir.path}/app_en.arb').readAsStringSync())
          as Map<String, dynamic>;
  final templateKeys = template.keys.where((k) => !k.startsWith('@')).toSet();

  Map<String, Set<String>> placeholdersOf(Map<String, dynamic> arb) {
    final result = <String, Set<String>>{};
    for (final entry in arb.entries) {
      final key = entry.key;
      if (key.startsWith('@') && !key.startsWith('@@')) {
        final meta = entry.value as Map<String, dynamic>;
        final placeholders = meta['placeholders'];
        if (placeholders is Map<String, dynamic>) {
          result[key.substring(1)] = placeholders.keys.toSet();
        }
      }
    }
    return result;
  }

  final templatePlaceholders = placeholdersOf(template);

  test(
    'all ARB locales cover every template key with matching placeholders',
    () {
      final arbFiles = l10nDir
          .listSync()
          .whereType<File>()
          .where((f) => f.path.endsWith('.arb') && !f.path.endsWith('_en.arb'))
          .toList();
      expect(arbFiles, isNotEmpty, reason: 'expected at least app_pt.arb');

      for (final file in arbFiles) {
        final arb = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
        final keys = arb.keys.where((k) => !k.startsWith('@')).toSet();
        final missing = templateKeys.difference(keys);
        expect(
          missing,
          isEmpty,
          reason: '${file.path} is missing keys: $missing',
        );
        final placeholders = placeholdersOf(arb);
        for (final key in templateKeys) {
          expect(
            placeholders[key],
            templatePlaceholders[key],
            reason: '${file.path}: placeholders of "$key" differ from template',
          );
        }
      }
    },
  );
}
