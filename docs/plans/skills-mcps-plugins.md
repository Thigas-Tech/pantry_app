# Pesquisa — Skills, MCPs, Plugins, CI/CD Nix, Open Food Facts (Pantry App)

Fonte: agente pesquisador (web), sessao de restart do projeto.

## Skills Flutter/Dart
- flutter/agent-plugins (skills oficiais Agent Skills p/ Flutter: l10n, testes integracao) — https://github.com/flutter/agent-plugins
- Docs oficiais agent skills Dart/Flutter — https://docs.flutter.dev/ai/agent-skills
- MADTeacher/mad-agents-skills (inclui skill Drift/SQLite offline-first) — https://github.com/MADTeacher/mad-agents-skills
- VoltAgent/awesome-agent-skills (lista curada 1000+) — https://github.com/VoltAgent/awesome-agent-skills

## MCP servers uteis
- Context7 (docs de libs no contexto) — https://github.com/upstash/context7
- MCP oficial (fetch/http, sqlite, github) — https://github.com/modelcontextprotocol/servers
- mcp-server-sqlite — https://github.com/8LWXpg/mcp-server-sqlite
- Dart MCP Server oficial (analyze/format/test/devtools) — https://github.com/dart-lang/ai/tree/main/pkgs/dart_mcp_server
- awesome-mcp-servers — https://github.com/wong2/awesome-mcp-servers

## Pacotes pub.dev / extensoes
- VS Code Flutter + Dart (Dart-Code) — https://dartcode.org/
- drift/drift_flutter (ORM SQLite reativo, padrao offline-first) — https://pub.dev/packages/drift
- mobile_scanner (CameraX + ML Kit) — https://pub.dev/packages/mobile_scanner
- flutter_local_notifications — https://pub.dev/packages/flutter_local_notifications
- openfoodfacts-dart (wrapper oficial API OFF) — https://pub.dev/packages/openfoodfacts

## CI/CD com Nix p/ Flutter
- cachix/install-nix-action — https://github.com/cachix/install-nix-action
- Cachix (cache binario entre runs) — https://www.cachix.org/
- android-emulator-runner (emulador headless KVM no CI) — https://github.com/marketplace/actions/android-emulator-runner
- Guia flake Flutter+Nix — https://manuelplavsic.ch/articles/flutter-environment-with-nix/
- NixOS Wiki Flutter — https://wiki.nixos.org/wiki/Flutter
- Pipeline recomendado: install-nix-action -> nix develop -> flutter test (unit/widget) job rapida; job separada c/ emulador p/ integration tests

## Open Food Facts API v3 (leitura sem auth, User-Agent obrigatorio)
- Docs oficiais API — https://openfoodfacts.github.io/openfoodfacts-server/api/
- Lookup por barcode: GET https://world.openfoodfacts.org/api/v3/product/{barcode}?fields=...
- Cheatsheet (fields, lc, cc) — https://openfoodfacts.github.io/openfoodfacts-server/api/ref-cheatsheet/
- Condicoes de uso / rate limits — https://support.openfoodfacts.org/help/en-gb/12-api-data-reuse/94-are-there-conditions-to-use-the-api
