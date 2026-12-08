#!/usr/bin/env bash
# Prints version + sdk constraint for the last N versions of a package.
set -euo pipefail
PKG="$1"
N="${2:-12}"
curl -s --max-time 20 "https://pub.dev/api/packages/$PKG" | PKG="$PKG" N="$N" python3 -c '
import sys, json, os
d = json.load(sys.stdin)
vs = d["versions"][-int(os.environ["N"]):]
for v in reversed(vs):
    sdk = v.get("pubspec", {}).get("environment", {}).get("sdk", "?")
    print(v["version"], "| retracted" if v.get("retracted") else "", "|", sdk)
'
