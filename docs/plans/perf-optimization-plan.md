# Plano de Otimização de Performance — Pantry App (rascunho do perf-researcher, 2026-12-08)

(Conteúdo completo entregue pelo subagente perf-researcher — resumo executivo e 6 seções: profiling/baseline, UI/render, rede e dados incl. gRPC/protobuf, bateria/processamento, disco, plano faseado com métricas. Ver mensagem do agente na conversa para o texto integral; pontos-chave abaixo.)

## Resumo executivo (verbatim do agente)
Gargalos: UI que reconstrói demais + imagens sem cache; rede OFF sem fields=/cache/HTTP2-3; SQLite sem batching/PRAGMAs; falta de baseline. 3 fases: F1 medições + baixo custo/alto impacto; F2 cache binário protobuf + HTTP/3 via cronet; F3 gRPC só para backend próprio (OFF não tem gRPC público). Metas: cold start < 1,5s p50, ≤30 KB/scan, ≤5 KB/sync delta, 0 wake locks, <1% frames janky.

## Pontos a validar criticamente
1. Impeller "já padrão desde Flutter 3.27" — confirmar para 3.41.9 Android.
2. cronet_http e QUIC/HTTP3 no Android — cobertura real e fallback.
3. protobuf em BLOBs SQLite vs JSON — ganho real para caches pequenos; custo do protoc_plugin.
4. gRPC para backend próprio futuro —faz sentido vs REST+WebSocket/SSE.
5. PRAGMAs WAL/NORMAL etc. no sqflite Android.
6. WorkManager constraints e alarmes inexatos.
7. Métricas proposées são mensuráveis no CI/emulador atual?
