# Pesquisa — dart analyze vs flutter analyze + rule sets (lint-researcher)

## dart analyze vs flutter analyze
- Mesmo analisador (package:analyzer), mas flutter analyze usa o analyzer do SDK Flutter no contexto do projeto Flutter (plugins Flutter, defaults do framework). dart analyze usa o Dart SDK puro.
- No nosso shell Nix, `dart` vem junto do pacote flutter (bin/dart do SDK empacotado) → mesma versão do analyzer; com analysis_options.yaml próprio (very_good_analysis) o resultado é idêntico. Mantemos `dart analyze` (pedido do usuário, mais rápido, sem overhead da CLI Flutter).
- Docs: https://dart.dev/tools/dart-analyze | https://docs.flutter.dev/reference/flutter-cli
- Flags: --fatal-infos e --fatal-warnings existem nos dois (https://dart.dev/tools/dart-analyze)

## Rule sets
- lints (core/recommended, Dart team) — pub.dev/packages/lints
- flutter_lints (Flutter team, superset recomendado p/ apps) — pub.dev/packages/flutter_lints
- very_good_analysis (mais estrito, padrão de mercado) — pub.dev/packages/very_good_analysis
- pedantic/effective_dart (históricos, migrar p/ lints)
- dart_code_metrics (dcm.dev — métricas extras como plugin do analyzer)
- custom_lint (framework de plugins do Remi Rousselet) — pub.dev/packages/custom_lint
- riverpod_lint (plugin custom_lint p/ Riverpod) — pub.dev/packages/riverpod_lint
- Não existe rule set "strict" oficial além de core/recommended; o teto oficial é very_good_analysis + language modes strict-* (strict-cast, strict-inference, strict-raw-types)

## Config custom_lint + riverpod_lint
dev_dependencies: custom_lint + riverpod_lint
analysis_options.yaml:
  analyzer:
    plugins:
      - custom_lint
  custom_lint:
    plugins:
      - riverpod_lint
Rodar: dart run custom_lint

## analysis_options / formatter
- formatter: page_width: 80 (dart format padrão 80)
- Docs: https://dart.dev/tools/analysis | https://dart.dev/tools/dart-format
