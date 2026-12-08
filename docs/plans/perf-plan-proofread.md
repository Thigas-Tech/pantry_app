# Proof-read do plano de performance (perf-validator, 2026-12-08)

Parecer: APROVAR COM AJUSTES e reordenar fases.

## Erros/inflagens corrigidos
- cronet_http/QUIC: OFF nao anuncia HTTP/3 hoje (issue openfoodfacts-infrastructure#679) -> ganho ~0; custo real = Play Services ou +MB no APK (embedded) e atrito em testes/CI Nix. Rebaixar para fase opcional com A/B medido.
- protobuf em caches locais: over-engineering (cache ja esta em SQLite; gargalo e I/O, nao serializacao). Manter JSON.
- gRPC: fora de escopo — OFF e REST-only, sem gRPC publico.
- Impeller: ja e padrao no Android API 29+ desde Flutter 3.27; nao precisa habilitar.
- PRAGMAs WAL/NORMAL/mmap: seguras com ressalvas (WAL cria -wal/-shm; synchronous=NORMAL pode perder ultimo commit em queda de energia — ok para cache, nao para inventario; app e majoritariamente leitura, ganho e modesto).
- AndroidScheduleMode.inexact e do flutter_local_notifications (nao do workmanager); WorkManager padrao ja e inexact — evitar setExpedited/exact.

## Riscos omitidos
- main() await antes do runApp (init de notificacoes + DB + prune) e o maior veto ao cold start — atacado na Fase 1 revisada.
- cronet_http usa JNI e nao inicializa em flutter test (VM pura) — import condicional necessario.
- CI Nix pode precisar de toolchain extra para cronet; NDK 29 cobre 16KB pages.
- Faltam frentes: tamanho do app (--analyze-size, split-per-abi, tree-shaking de fontes, deferred components, lazy routes).

## Plano revisado (enxuto)
Fase 0 baseline (first frame, --analyze-size, tamanho do DB, KB/scan) -> Fase 1 cold start (init nao bloqueante, cached_network_image com limite) -> Fase 2 SQLite (WAL/NORMAL/indices, checkpoint com -wal/-shm) -> Fase 3 bateria (WorkManager inexact, notificacoes inexact) -> Fase 4 tamanho (AAB/split-per-abi/analyze-size) -> Fase 5 rede: NAO fazer cronet/protobuf/gRPC agora.

Metricas de aceite: cold start < 1.5s release mid-range; <=30KB/scan; sem regressao em testes/CI; AAB sem aumento; offline-first preservado.
