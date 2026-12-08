# Plano de Implementação — Histórico de Preços por Loja + Tela de Métricas/Dados

> Projeto: Pantry App (Flutter, Android-only, offline-first)
> Repo: `/home/thiago/Projects/pantry_app`
> Este documento é um PLANO apenas — nenhuma alteração foi feita no repositório.

---

## 1. Motivação e lições do código antigo (commit `63e18998e`)

O commit `63e18998e` ("refactor: remove price tracking and the stats screen (#443)") removeu ~22 mil linhas de um subsystem de preços que já existia. Recuperamos de `git show 63e18998e^:<path>` as seguintes lições de design:

- **`docs/architecture/PRICE_TRACKING.md`**: tabela `prices` sem FKs (observações de preço são registros próprios do usuário e sobrevivem a flushes do cache de produtos e à deleção de despensas); ordenação determinística `COALESCE(date_purchased, date_added) DESC, id DESC`; escopo por `inventory_id`; ciclo de sync `local_only → pending → synced/failed`; proof (foto do recibo) obrigatório para sync com Open Prices.
- **`lib/database/price_dao.dart`** (633 linhas): CRUD completo com `toMap`/`fromMap`, `listByBarcode`, `getLatest`, agregações. Base pronta para reaproveitar.
- **`lib/database/store_dao.dart`**: tabela `stores` normalizada, lookup case-insensitive, truncate em 100 chars.
- **`lib/models/pantry_stats.dart`** (freezed): modelo agregado com `monthlySpending`, `storeSpending`, `nutriscoreByStore`, distribuições etc.
- **`lib/screens/stats_screen.dart` + `lib/widgets/price_history_chart.dart`**: usavam **fl_chart** (`LineChart`, `PieChart`, `BarChart`) — fl_chart é a escolha establecida do projeto (o `pubspec.yaml` atual não a inclui; será re-adicionada).
- **`test/screens/stats_screen_golden_test.dart`** e `test/widgets/price_history_chart_test.dart`: padrões de teste com golden e `RepaintBoundary` para não invalidar listas ao redor durante interação do gráfico.
- **Armadilhas documentadas** que DEVEM ser re-resolvidas neste plano: preços legados sem tamanho de embalagem, unidades incompatíveis (g vs peças), multiembalagem ("3 x 150 g" = total 450 g), fallback de preço cheio,eo Pi de retenção (`deleteStale` nunca apaga `pending`).

Contexto atual pós-restart (v2 de schema): MVP tem products/inventory/shopping list, cliente OFF com ETag/429/gzip, cache protobuf (`products.payload` BLOB via `protos/product_cache.proto`), cache de imagens WebP, l10n en+pt via ARB, Riverpod 3.x, sqflite com migrações em `_applyMigrations` (`database_helper.dart`, `_databaseVersion = 2`).

---

## 2. Esquema do banco — migração SQLite v2 → v3

### 2.1 Novas tabelas (migração v3 em `_applyMigrations`)

Nunca editar o passo v2 já shipado; adicionar `if (oldVersion < 3) { ... }` e subir `_databaseVersion` para 3.

```sql
-- Lojas normalizadas (recuperado de store_dao.dart antigo)
CREATE TABLE stores (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  name TEXT NOT NULL UNIQUE COLLATE NOCASE
);

-- Observações de preço por loja (adaptado do prices antigo)
CREATE TABLE price_entries (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  barcode TEXT NOT NULL,                 -- sem FK: sobrevive a flushes do cache
  store_id INTEGER REFERENCES stores(id) ON DELETE SET NULL,
  store_name TEXT,                       -- snapshot do nome (loja pode ser renomeada/deletada)
  price REAL NOT NULL CHECK (price >= 0),
  currency TEXT NOT NULL DEFAULT 'BRL', -- ISO 4217
  date_purchased INTEGER NOT NULL,       -- epoch ms
  receipt_image_path TEXT,               -- link/foto do recibo (WebP local, cache gerenciado)
  package_quantity REAL,                 -- ex.: 12 (ovos), 500 (g)
  package_unit TEXT,                     -- 'pieces', 'g', 'kg', 'ml', 'L'
  is_discounted INTEGER NOT NULL DEFAULT 0,
  regular_price REAL,
  notes TEXT,
  source TEXT NOT NULL DEFAULT 'manual', -- 'manual' | 'open_prices' | 'grpc'
  sync_status TEXT NOT NULL DEFAULT 'local_only', -- local_only|pending|synced|failed
  remote_id INTEGER,                     -- id remoto (Open Prices / gRPC backend)
  inventory_id INTEGER NOT NULL DEFAULT 1 REFERENCES inventories(id),
  date_added INTEGER NOT NULL
);
CREATE INDEX idx_price_entries_barcode ON price_entries(barcode);
CREATE INDEX idx_price_entries_store ON price_entries(store_id);
CREATE INDEX idx_price_entries_date ON price_entries(date_purchased);
CREATE INDEX idx_price_entries_sync ON price_entries(sync_status);
CREATE INDEX idx_price_entries_barcode_inv_date
  ON price_entries(barcode, inventory_id, date_purchased, id);
```

Decisões de design:
- **Sem FK em `barcode`** (lição do código antigo): o preço sobrevive a remoções do produto do cache.
- **`store_id` + `store_name` snapshot**: normalização para autocomplete/dedupe + snapshot para histórico estável.
- **`receipt_image_path`**: prova em arquivo WebP local (mesma pipeline do `product_image_cache.dart`), não BLOB no banco.
- **Retenção**: `deleteStale` nunca apaga `sync_status = 'pending'`; janela configurável em Settings; retention <= 0 = manter sempre.

### 2.2 Testes de migração

Espelhar `test/unit/database_migration_test.dart`: criar banco v2 num arquivo real via `sqflite_common_ffi`, reabrir via `DatabaseHelper` (v3) e verificar `onUpgrade`, colunas novas, índices ebel<|reserved_token_163648|>ack de dados antigos (products/inventory intactos).

---

## 3. Camada de dados e providers (Riverpod 3.x)

### 3.1 Modelos (`lib/models/`)
- `store.dart` — `Store({id, name})` (recuperar do antigo, sem freezed — modelo simples basta; o antigo usava freezed, manter consistência com o projeto atual que usa classes simples como `Product`).
- `price_entry.dart` — `PriceEntry` imutável com `toMap`/`fromMap`, constantes `priceSyncLocalOnly/Pending/Synced/Failed`.
- `price_history_point.dart` — ponto do gráfico `{date, amount, storeName}` (recuperado do antigo).
- `product_metrics.dart` — agregado da tela de métricas: dados do produto (origem, nutriscore), série de preços por loja, loja mais barata, gasto mensal.

### 3.2 DAOs (`lib/database/`)
- `store_dao.dart` — CRUD + `getByName` case-insensitive + autocomplete (`LIKE 'prefix%'`).
- `price_entry_dao.dart` — CRUD + queries de agregação:
  - `listByBarcode(db, barcode, {inventoryId})` ordenado por `date_purchased DESC, id DESC`;
  - `getLatestPerStore(db, barcode, {inventoryId})` — `GROUP BY store_id` pegando o preço mais recente de cada loja (janela ou `MAX(date_purchased)`);
  - `cheapestStore(db, barcode, {inventoryId})` — loja com menor preço recente (normalizando por `package_quantity/package_unit` quando ambos existem → preço por unidade);
  - `monthlySpending(db, {inventoryId, months})` — `strftime('%Y-%m', date_purchased/1000, 'unixepoch') GROUP BY`;
  - `spendingByStore(db, {inventoryId})`;
  - `deleteStale(db, olderThanMillis)` preservando `pending`.

### 3.3 Providers (`lib/providers/`)
Seguir o padrão atual (`inventory_provider.dart`: DAO via `Provider`, listas via `FutureProvider`, mutações como funções top-level que chamam `ref.invalidate`):
- `storeDaoProvider`, `priceEntryDaoProvider`
- `storeListProvider` (FutureProvider, autocomplete em `searchStoresProvider(query)`)
- `priceHistoryProvider(barcode)` — série completa do produto
- `latestPricePerStoreProvider(barcode)` — comparação entre lojas
- `cheapestStoreProvider(barcode)` — sugestão de loja mais barata
- `monthlySpendingProvider` — gasto ao longo do tempo
- `productMetricsProvider(barcode)` — agrega produto (cache/SQLite) + preços + métricas numa única leitura
- `priceEntryControllerProvider` — mutações (add/edit/delete) com invalidação e undo via `SnackbarHelper`

---

## 4. Telas e widgets

### 4.1 Entrada de preço
- `lib/widgets/price_entry_sheet.dart` — bottom sheet (recuperar do antigo, 562 linhas de teste existiam): barcode pré-preenchido, campo de preço com máscara, autocomplete de loja (tabela `stores`), data (default hoje), foto do recibo (câmera/galeria → WebP via pipeline existente), quantidade/unidade da embalagem, desconto.
- Entry points: detalhe do produto (`product_detail_screen.dart`), card de inventário (`inventory_card.dart`), fluxo de compra da shopping list (ao marcar item como comprado, opcionalmente pedir preço+loja).

### 4.2 Histórico de preços por loja
- `lib/screens/price_history_screen.dart` — lista de observações + `PriceHistoryChart` (fl_chart `LineChart`), uma linha por loja (multi-série com legenda = nome da loja), tooltip com data/preço/loja (texto em widget `visibleForTesting`, pois o tooltip do fl_chart é pintado em canvas e não é achável por finders).

### 4.3 Tela de Métricas/Dados ("Estatísticas")
Nova aba na `PantryShell` (NavigationBar passará a ter 5 destinos: Pantry, Scan, Shopping, **Dados**, Settings) ou rota em Settings — decisão de UX a tomar;推荐 nova aba dedicada:
- `lib/screens/metrics_screen.dart` com secciones:
  1. **Ficha do produto**: origem (`api`/`manual`), nutriscore (badge existente `nutriscore_badge.dart`), categoria, marca;
  2. **Evolução de preço por loja**: `LineChart` multi-série (fl_chart), uma série por loja, eixo X = data, tooltip com loja+preço;
  3. **Sugestão de loja mais barata**: card com loja vencedora + economia % vs média das demais (normalizando por unidade quando possível);
  4. **Gasto ao longo do tempo**: `BarChart` mensal (fl_chart) + total do mês corrente;
  5. **Gasto por loja**: `PieChart` (opcional) ou lista.
- `lib/widgets/price_history_chart.dart`, `lib/widgets/spending_bar_chart.dart`, `lib/widgets/cheapest_store_card.dart`, `lib/widgets/metrics_section.dart`.
- Todos os gráficos dentro de `RepaintBoundary`; estados vazios com l10n; respektar futuras preferências de "ocultar valores monetários".

### 4.4 Dependência
Adicionar `fl_chart` ao `pubspec.yaml` (já foi uso do projeto pré-#443; versão atual stabile — verificar changelog no pub.dev durante a implementação; o changelog recente mostra correções de memory leak em LineChart/BarChart).

---

## 5. Comparação de preços entre lojas

- `cheapestStoreProvider(barcode)`: query `getLatestPerStore` → para cada loja, preço mais recente; se `package_quantity/package_unit` presentes e compatíveis, comparar **preço por unidade** (`price / package_quantity`); senão comparar preço cheio.
- Empate → loja com compra mais recente; sem dados → estado vazio com CTA "registrar preço".
- Exibir delta: "R$ x,xx mais barato que a média" e "% abaixo da média".
- Considerar janela de "preço recente" (ex.: últimos 90 dias) configurável, para não comparar com preços muito antigos.

---

## 6. Gráficos (fl_chart)

- `LineChart` para evolução de preço (multi-série por loja, cores determinísticas por `store_id` via hash → `Color`); `BarChart` para gasto mensal; `PieChart` para participação por loja.
- Boas práticas: `RepaintBoundary` ao redor de cada gráfico; tooltips com texto montado em função `visibleForTesting` (canvas não é legível por widget tests); um ponto único renderizado como dot visível; lista vazia → `SizedBox.shrink()`; títulos de eixo via `SideTitles` com formatação de data (intl) e de moeda.
- Testes: golden test do gráfico (`test/screens/goldens/`) + widget test de tooltip/estados.

---

## 7. Testes

- **Unit** (`test/unit/`): `store_dao_test.dart`, `price_entry_dao_test.dart` (com `sqflite_common_ffi`, in-memory), teste de migração v2→v3 (expandir `database_migration_test.dart`), testes de agregação (cheapest store, spending mensal, normalização por unidade), teste de l10n coverage (o CI já exige cobertura — `l10n_coverage_test.dart`).
- **Widget** (`test/widget/`): `price_entry_sheet_test.dart`, `price_history_chart_test.dart`, `metrics_screen_test.dart`, golden do gráfico.
- **Mocks** com mocktail (padrão do projeto); DAOs recebem `Database` por parâmetro para testabilidade.
- E2E opcional em `integration_test/` (fluxo: registrar preço → ver gráfico → ver sugestão de loja).

---

## 8. l10n (en + pt)

- Todas as strings novas em `lib/l10n/app_en.arb` e `lib/l10n/app_pt.arb` (+ `app_pt_BR.arb` se o projeto mantiver), rodando `flutter gen-l10n`.
- Chaves sugeridas: `metricsTab`, `priceHistoryTitle`, `addPrice`, `storeLabel`, `cheapestStore`, `cheapestStoreSavings`, `priceEvolution`, `spendingOverTime`, `spendingByStore`, `perUnit`, `receiptPhoto`, `priceEntrySaved`, `priceDeleted`, `noPricesYet`, `monthlySpending`, `productOrigin`, `nutriscoreLabel`, `priceChartTooltip`, etc.
- O gate de CI (`untranslated-messages-file`) cobre keys faltantes automaticamente.

---

## 9. Performance

- **Cache protobuf já existente**: `products.payload` BLOB + ETag — a tela de métricas lê o produto do cache local (decode protobuf) sem I/O de rede; só revalida com `If-None-Match` quando online e stale (>60 dias).
- **Imagens**: recibo em WebP reutilizando `product_image_cache.dart` (encode bounded, diretório gerenciado via `path_provider`); nunca BLOB no SQLite.
- **Consultas**: índices dedicados (`idx_price_entries_barcode_inv_date` etc.); agregações feitas em SQL (`GROUP BY`, `strftime`), não em Dart; paginação/limit na listagem de histórico.
- **Charts**: `RepaintBoundary`, dados pré-agregados pelo DAO, evitar rebuild da lista durante interação (fl_chart cuida do estado de toque internamente).
- **Retenção**: `deleteStale` periódico (workmanager/manual no startup) com janela configurável; nunca apaga `pending`.
- **Offline-first**: 100% dos dados de preço são locais; rede só para sync opcional.

---

## 10. Alimentando o futuro backend gRPC

- Estender `protos/` com `price_cache.proto` espelhando `price_entries` (`PriceEntry` message: barcode, store, price, currency, date_purchased, receipt ref, sync_status, remote_id) — mesmo padrão do `product_cache.proto` (payload BLOB + etag/last_synced para revalidação).
- Colunas `sync_status`/`remote_id` já preverveem o ciclo **outbox**: `local_only → pending → synced`; `failed` permite retry. O cliente gRPC (futuro) consome a fila `pending` e marca `synced` com `remote_id`.
- `source = 'grpc'` distinguish dados vindos do backend de `manual`/`open_prices`.
- Manter compatibilidade de schema: o backend nunca é fonte única — o SQLite local continua autoritativo (offline-first), o gRPC é sync/backup e futuramente crowdsourcing de preços (Open Prices / community).

---

## 11. Ordem de implementação sugerida (PRs)

1. **PR-1**: migração v2→v3 + `stores`/`price_entries` + DAOs + modelos + testes de migração/DAO.
2. **PR-2**: providers + `price_entry_sheet` + entry points (detalhe do produto, shopping) + l10n + testes unit/widget.
3. **PR-3**: `price_history_screen` + `PriceHistoryChart` (fl_chart) + testes/golden.
4. **PR-4**: `metrics_screen` (aba nova) com evolução por loja, loja mais barata, gasto mensal por loja + l10n + testes.
5. **PR-5**: proto `price_cache.proto` + campos de sync prontos para gRPC (sem cliente ainda) + documentação.

Cada PR passa pelos gates do AGENTS.md: `dart format`, `dart analyze --fatal-infos --fatal-warnings`, `custom_lint`, `flutter test`.
