#!/usr/bin/env bash
# Lists the newest pub.dev version of each package whose Dart SDK lower bound
# is compatible with the current Dart SDK (passed as $1, e.g. 3.11.5).
set -euo pipefail
DART="$1"
for pkg in sqflite sqflite_common_ffi flutter_riverpod mobile_scanner \
  flutter_local_notifications flutter_timezone internet_connection_checker \
  dynamic_color very_good_analysis custom_lint riverpod_lint mocktail \
  fake_async http intl shared_preferences path timezone; do
  curl -s --max-time 20 "https://pub.dev/api/packages/$pkg" | DART="$DART" PKG="$pkg" python3 -c '
import sys, json, re, os
d = json.load(sys.stdin)
dart = tuple(int(x) for x in os.environ["DART"].split("."))
best = None
for v in d["versions"]:
    if v.get("retracted"):
        continue
    sdk = v.get("pubspec", {}).get("environment", {}).get("sdk", "")
    m = re.search(r">=\s*([0-9]+)\.([0-9]+)\.([0-9]+)", sdk)
    if not m:
        continue
    if tuple(map(int, m.groups())) <= dart:
        best = v["version"]
print(os.environ["PKG"], best)
'
done
