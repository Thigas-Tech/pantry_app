#!/usr/bin/env bash
# Prints version, sdk constraint and analyzer_plugin dep for each version of a package.
set -euo pipefail
PKG="$1"
curl -s --max-time 20 "https://pub.dev/api/packages/$PKG" | PKG="$PKG" python3 -c '
import sys, json, os
d = json.load(sys.stdin)
for v in reversed(d["versions"]):
    ps = v.get("pubspec", {})
    sdk = ps.get("environment", {}).get("sdk", "?")
    deps = ps.get("dependencies", {})
    ap = deps.get("analyzer_plugin", deps.get("dev_dependencies", {}).get("analyzer_plugin", "-"))
    cl = deps.get("custom_lint", deps.get("dev_dependencies", {}).get("custom_lint", "-"))
    print(v["version"], "| sdk:", sdk, "| analyzer_plugin:", ap, "| custom_lint:", cl)
'
