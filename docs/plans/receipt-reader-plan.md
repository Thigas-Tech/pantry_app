# Plano de Implementação — Leitor de Cupom Fiscal (NFC-e) via QR Code

Projeto: Pantry App (Flutter, somente Android, repo em `/home/thiago/Projects/pantry_app`)
Branch sugerida: `feat/nfce-receipt-reader`

## 1. Objetivo e fluxo de alto nível

1. Usuário escaneia o QR Code do cupom fiscal (NFC-e, modelo 65) na tela de scanner existente.
2. O app extrai a **chave de acesso (44 dígitos)** da URL do QR Code.
3. O app baixa os dados da nota na **consulta pública da SEFAZ/autorizadora** da UF emissora (a UF é derivada dos 2 primeiros dígitos da chave — código IBGE) e faz o parse dos itens (`cProd`, `xProd`, `cEAN`, `qCom`, `uCom`, `vUnCom`, `vProd`) e do emitente (`emit/CNPJ`, `emit/xFant`).
4. Para cada item: se `cEAN` existe no cache local de produtos ou há um **alias** salvo (loja + código + descrição → barcode), usa direto. Senão, abre a tela de revisão e pergunta **uma vez** ao usuário qual produto é aquele item.
5. A resposta do usuário é gravada na tabela `product_aliases`, de modo que notas futuras da **mesma loja com o mesmo código/descrição não perguntam de novo**.
6. Os itens são adicionados ao inventário (pantry) ativo/selecionado, com **preço unitário, total e loja (CNPJ/nome)** registrados, criando produtos `source: 'manual'` quando necessário.

## 2. Pesquisa: formato do QR Code da NFC-e

- O QR Code do DANFE NFC-e embute uma **URL de consulta pública**, no formato versão 1
  (`https://<portal>/NFCE-COM.aspx?chNFe=<44 dígitos>&...`) ou versão 2 (NT 2015.002), com parâmetros separados por `|`:
  `https://<portal-da-UF>?p=<chNFe>|<versãoQR=2>|<tpAmb: 1=produção, 2=homologação>|<dia da emissão>|<vNF>|<vICMS>|<digVal>|<cIdToken>|<cHashQRCode>`
- A **chave de acesso tem 44 dígitos numéricos**: `cUF(2, IBGE) + AAMM(4) + CNPJ(14) + mod(2, =65) + série(3) + nNF(9) + tpEmis(1) + cNF(8) + cDV(1)`.
  - Os 2 primeiros dígitos identificam a UF emissora → qual SEFAZ/autorizadora consultar.
  - O dígito verificador (44º) é módulo 11; validar antes de chamar a rede.
- Consulta pública oficial por UF (não existe portal nacional unificado para NFC-e de varejo; a página nacional `nfce.encat.org` também existe para alguns casos):
  - **SVRS** (Sefaz Virtual RS, hospeda a maioria das UFs: AC, AL, AP, ES, PB, RR, SC, SE, TO, entre outras):
    `https://dfe-portal.svrs.rs.gov.br/NFCe/NFCeConsultaPublica.aspx?chNFe=<chave>`
  - **SP**: `https://www.nfce.fazenda.sp.gov.br/consultaNFCe/...` / portal `www.nfce.fazenda.sp.gov.br`
  - **RJ**: `http://www4.fazenda.rj.gov.br/consultaNFCe/QRCode?...`
  - Demais UFs com SEFAZ própria (MT, PR, MS, BA, CE, GO, AM, MA, PA, PE, PI, RN, DF...): cada uma publica sua URL de consulta no "endereço de consulta" impresso no cupom — ver lista em `github.com/icaroraci/libnfc` (issue #4) e portal `nfe.fazenda.gov.br`.
- **Limitação real importante**: a consulta pública oficial retorna **HTML (página DANFE)**, não XML. O XML completo via webservice SOAP da SEFAZ (`NFeDistribuicaoDFe` / consulta por chave) **exige certificado digital (e-CPF/e-CNPJ)**, inviável para um app de consumidor. APIs de terceiros (NFE.io, FiscalAPI, MeuDanfe...) entregam XML só pela chave, mas são pagas e colocam dados fiscais do usuário em servidor externo (ver §9 LGPD). Portanto o plano adota:
  - **Fonte primária**: página HTML da consulta pública da UF (derivada da chave), com parse dos itens direto da tabela do DANFE web.
  - **Fonte secundária**: o app também aceita **XML colado/importado** (ex.: usuário baixa o XML em um portal) — nesse caso o parse é XML puro com o pacote `xml`.
  - A abstração `NfeSource` isola isso: `HtmlConsultaSource` (padrão) e `XmlFileSource`. Se no futuro o app suportar certificado A1, basta plugar um `SoapSefazSource`.
- Itens no XML (`det/prod`): `cProd`, `cEAN`, `xProd`, `NCM`, `qCom`, `uCom`, `vUnCom`, `vProd`; emitente em `emit` (`CNPJ`, `xNome`, `xFant`); totais em `total/ICMSTot` (`vNF`, `vProd`, `vDesc`...). No HTML do DANFE web, os mesmos dados aparecem na tabela de itens.

## 3. Dependências (pubspec.yaml)

- Adicionar: `xml: ^7.0.0` (parse XML puro em Dart, DOM + XPath — para `XmlFileSource` e testes).
- Já existentes e reutilizadas: `mobile_scanner: ^7.3.0` (lê QR nativamente — `BarcodeFormat.qrCode`), `http: ^1.2.0` (chamadas à consulta pública), `sqflite`, `flutter_riverpod`, `internet_connection_checker`, `shared_preferences`, `protobuf`/`fixnum`.
- Não adicionar `qr_code_scanner` — `mobile_scanner` já cobre QR.

## 4. Camada de dados — Migração de schema v3

`DatabaseHelper._databaseVersion` passa de 2 para **3**; novo passo em `_applyMigrations` (nunca editar passos já enviados):

```sql
-- v3: cupons fiscais (NFC-e), itens do cupom e aliases de produtos
CREATE TABLE receipts (
  chave_acesso TEXT PRIMARY KEY,      -- 44 dígitos
  uf TEXT NOT NULL,                    -- ex.: 'SP', 'RJ' (derivada da chave)
  store_cnpj TEXT,
  store_name TEXT,
  emitted_at INTEGER,                  -- epoch ms (dhEmi do XML)
  total REAL,                          -- vNF
  status TEXT NOT NULL DEFAULT 'pending_fetch', -- pending_fetch | fetched | imported | error
  raw_source TEXT,                     -- 'qr' | 'xml' | 'manual'
  error_message TEXT,
  fetched_at INTEGER,
  inventory_id INTEGER,                -- pantry para onde foi importado (nullable)
  FOREIGN KEY(inventory_id) REFERENCES inventories(id)
);

CREATE TABLE receipt_items (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  chave_acesso TEXT NOT NULL,
  cprod TEXT NOT NULL,                 -- código interno do produto na loja
  cean TEXT,                           -- código de barras (pode ser 'SEM GTIN')
  description TEXT NOT NULL,           -- xProd
  quantity REAL NOT NULL,              -- qCom
  unit TEXT,                           -- uCom
  unit_price REAL,                     -- vUnCom
  total_price REAL,                    -- vProd
  resolved_barcode TEXT,               -- barcode do produto no app após resolução/alias
  needs_review INTEGER DEFAULT 0,      -- 1 se o usuário ainda não identificou
  inventory_item_id INTEGER,           -- linha criada em inventory (nullable até importar)
  FOREIGN KEY(chave_acesso) REFERENCES receipts(chave_acesso) ON DELETE CASCADE,
  FOREIGN KEY(resolved_barcode) REFERENCES products(barcode),
  FOREIGN KEY(inventory_item_id) REFERENCES inventory(id)
);
CREATE INDEX idx_receipt_items_chave ON receipt_items(chave_acesso);

CREATE TABLE product_aliases (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  store_cnpj TEXT NOT NULL,            -- chave do alias: loja + código + descrição normalizada
  cprod TEXT NOT NULL,
  description_norm TEXT NOT NULL,      -- xProd em lowercase sem espaços extras
  barcode TEXT NOT NULL,               -- produto do app ao qual esse item se refere
  created_at INTEGER NOT NULL,
  UNIQUE(store_cnpj, cprod, description_norm),
  FOREIGN KEY(barcode) REFERENCES products(barcode)
);
CREATE INDEX idx_aliases_lookup ON product_aliases(store_cnpj, cprod, description_norm);

-- v3 também: preço/loja no item de inventário (para "último preço pago")
ALTER TABLE inventory ADD COLUMN last_unit_price REAL;
ALTER TABLE inventory ADD COLUMN purchase_store TEXT;
```

- DAOs novos: `receipt_dao.dart` (CRUD de `receipts` + `receipt_items`), `alias_dao.dart` (`findAlias(storeCnpj, cprod, xProd)`, `upsertAlias(...)`).
- `Product.source` continua obedecendo a regra do AGENTS.md: produtos criados a partir de cupom são **`manual`** (não vêm do OFF).
- **Impacto protobuf**: nenhum obrigatório. `protos/product_cache.proto` (`CachedProduct`) não muda — o cache de produtos continua igual. Opcional futuro: novo arquivo `protos/receipt.proto` com `Receipt`/`ReceiptItem` para sincronização gRPC; deixar para quando o backend existir. `tool/gen_protos.sh` só roda se o novo proto for criado.

## 5. Serviços

- `lib/services/nfce_qr_parser.dart` — extrai a chave de acesso de uma URL de QR Code NFC-e (formatos v1 `chNFe=` e v2 `p=chave|...`), valida os 44 dígitos e o DV (módulo 11), deriva UF (2 primeiros dígitos → código IBGE → sigla) e retorna `NfceQrData(chave, uf, url)`.
- `lib/services/nfce_uf_registry.dart` — mapa UF → endpoint de consulta pública (SVRS como padrão para a maioria; SP, RJ, MT, PR, MS, BA, etc. próprios). Constante, atualizável.
- `lib/services/nfce_client.dart` — usa `http` com timeout (ex.: 20 s) para baixar a consulta pública da UF; retorna HTML ou XML; trata erros (404 nota não encontrada, 503 SEFAZ fora do ar, nota em contingência). **Nunca logar a chave completa** (é dado fiscal sensível — logar apenas `chave.substring(0,8)…`).
- `lib/services/nfce_parser.dart` — parse do XML com `xml` (`findAllElements('prod')`, ler `cProd/cEAN/xProd/qCom/uCom/vUnCom/vProd`, `emit/CNPJ`, `emit/xFant`, `total/ICMSTot/vNF`, `infNFe/dhEmi`) e parse equivalente do HTML do DANFE web; ambos produzem o mesmo modelo `ParsedReceipt`.
- `lib/models/receipt.dart`, `lib/models/receipt_item.dart`, `lib/models/product_alias.dart` — modelos puros com `fromMap`/`toMap`/`copyWith` no padrão dos modelos existentes.
- `lib/services/receipt_import_service.dart` — orquestra: chave → fetch → parse → resolução de aliases → fila de revisão → importação para o inventário (`InventoryDao.add` + `last_unit_price`/`purchase_store`) dentro de transação; grava `receipts`/`receipt_items`.

## 6. Providers (Riverpod, padrão do projeto)

- `lib/providers/receipt_provider.dart`:
  - `nfceQrParserProvider`, `nfceClientProvider` (mockável em testes com mocktail), `receiptDaoProvider`, `aliasDaoProvider`.
  - `fetchReceiptProvider(chave)` — FutureProvider que baixa + parseia + persiste `receipts`/`receipt_items` com status `fetched`.
  - `receiptItemsProvider(chave)` — lista itens com flag `needs_review`.
  - `resolveItemProvider` — aplica alias ou barcode conhecido; se nenhum, marca `needs_review`.
  - `importReceiptProvider` — adiciona itens ao inventário alvo e grava preço/loja.
  - `pendingReceiptsProvider` — cupons com `status = 'pending_fetch'` (fila offline), com um listener em `connectivityProvider` que reprocessa a fila quando a internet volta.
- Reuso: `connectivity_provider.dart` (`isOnlineProvider`) para decidir fetch agora vs. enfileirar.

## 7. Telas e UX

- **`ScannerScreen` (reuso)**: adicionar um `SegmentedButton`/toggle no topo: "Código de barras" vs "Cupom fiscal (QR)". No modo cupom, um `onDetect` filtrando `BarcodeFormat.qrCode` chama `nfceQrParser`; se a URL não for NFC-e (ex.: QR de pagamento Pix), mostra snackbar "isto não é um cupom fiscal". Mantém torch/câmera/histórico existentes. Permissão de câmera já existe.
- **`ReceiptReviewScreen` (nova)**: mostra loja (nome/CNPJ), data, total da nota e a lista de itens (descrição, qtd, unidade, preço unit., total). Itens já resolvidos (por `cEAN` no cache ou alias) aparecem com check; itens `needs_review` têm botão "Identificar". Ao tocar, abre busca no cache local + OFF (online) para escolher o produto; ao confirmar, grava o alias (`store_cnpj + cprod + descrição normalizada → barcode`) **e** o item fica resolvido. Tudo em um `ListView`, strings via l10n, feedback via `SnackbarHelper`.
- **Seletor de pantry**: antes de importar, se houver mais de um inventário, um dialog simples (ou o `activeInventoryProvider` padrão) define o destino; padrão = pantry ativo.
- **Importação**: botão "Adicionar N itens à despensa"; cria/atualiza linhas em `inventory` (se o barcode já existe naquele inventário, soma a quantidade — evita duplicar), grava `last_unit_price` e `purchase_store`, vincula `receipt_items.inventory_item_id`, muda `receipts.status` para `imported`. Snackbar com ação **Undo** (regra do AGENTS.md) que remove os itens criados.
- **Histórico de cupons** (opcional, fase 2): lista em Settings ou aba própria usando `receipts` (chave parcial, loja, data, total, status).

## 8. Tratamento offline

- Se `isOnlineProvider` for falso ou o fetch falhar por rede/timeout: grava `receipts` com `status='pending_fetch'` e `error_message`, enfileira a chave em `pendingReceiptsProvider`; **não pergunta nada ao usuário ainda**.
- Um `ref.listen(connectivityProvider, ...)` no provider reprocessa a fila (com backoff simples, ex.: 1ª retry imediato, depois a cada 5 min) quando reconectar.
- Notas já `fetched` são 100% utilizáveis offline (itens, aliases e importação funcionam sem rede, pois são dados locais).
- Duplicidade: `chave_acesso` é PRIMARY KEY — escanear o mesmo cupom de novo só atualiza/abre a tela de revisão, não duplica.

## 9. Privacidade / LGPD

- Todos os dados (chave, loja, itens, aliases, preços) ficam **somente no dispositivo** (SQLite); nada é enviado a servidores do app — o único tráfego é direto para o portal público da SEFAZ da UF, sem intermediários (não usar APIs de terceiros pagas que guardam dados fiscais).
- A NFC-e pode conter o **CPF do consumidor** quando identificado na compra: o parser **ignora e nunca extrai** `dest/CPF` (e não loga a chave completa — AGENTS.md regra 6).
- Sem analytics/telemetria sobre conteúdo de cupons; `product_aliases` é dado local do usuário e pode ser apagado em Settings ("Limpar dados fiscais" → apaga `receipts`, `receipt_items`, `product_aliases`).
- O app não precisa dehein nenhuma permissão nova além da câmera (já usada).

## 10. Testes (quality gates do AGENTS.md: mocktail, sqflite_common_ffi, flutter test)

- `test/fixtures/nfce_exemplo.xml` — XML de NFC-e de exemplo (2–3 itens, com e sem `cEAN`, emitente, totais) + `test/fixtures/nfce_qr_urls.txt` — URLs de QR v1 e v2.
- `test/unit/nfce_qr_parser_test.dart` — extração da chave nos dois formatos, DV válido/inválido, UF derivada, URL inválida.
- `test/unit/nfce_parser_test.dart` — parse do XML fixture: itens, códigos, preços, loja, total; parse do HTML fixture; nota cancelada/contingência.
- `test/unit/alias_dao_test.dart` — `findAlias` acerta após `upsertAlias` (mesma loja+código+descrição, descrição com capitalização/espaços diferentes); loja diferente não casa.
- `test/unit/receipt_dao_test.dart` — insert/fetch/update de `receipts`/`receipt_items`, cascade delete, status transitions.
- `test/unit/database_migration_test.dart` — estender o padrão existente: banco v2 reaberto vira v3 com as 3 tabelas novas + 2 colunas em `inventory` (sqflite_common_ffi em arquivo real, como no teste v1→v2).
- `test/unit/receipt_import_service_test.dart` — mocktail em `NfceClient`: fluxo completo chave→itens→alias→import; caso offline (cliente lança exceção) → `pending_fetch` na fila; idempotência (mesma chave de novo).
- `test/widget/receipt_review_screen_test.dart` — tela de revisão com provider override mockado: itens resolvidos vs. para identificar, confirmar identificação grava alias.
- `test/unit/l10n_coverage_test.dart` já existe — cobre automaticamente as novas chaves; adicionar todas em `app_en.arb` e `app_pt.arb` e rodar `flutter gen-l10n`.

## 11. Chaves de l10n (app_en.arb / app_pt.arb)

`scanReceipt`, `scanReceiptHint` ("Aponte a cámara para o QR Code do cupom"), `scanModeBarcode`, `scanModeReceipt`, `notAReceiptQr` ("Esse QR Code não é de cupom fiscal"), `fetchingReceipt` ("Baixando a nota fiscal..."), `receiptFetchFailed` ("Não foi possível baixar a nota agora — tenta de novo quando estiver online"), `receiptQueuedOffline` ("Sem internet: o cupom foi salvo e será processado depois"), `receiptReviewTitle` ("Revisar cupom"), `storeLabel`, `receiptTotal`, `identifyProduct` ("Identificar produto"), `unknownProductQuestion` ("Que produto é este?"), `aliasSaved` ("Produto identificado — próximos cupons desta loja não perguntam de novo"), `addItemsToPantry` ("Adicionar itens à despensa"), `itemsAdded` ("N itens adicionados à despensa"), `selectPantry` ("Escolher despensa"), `receiptHistory`, `clearFiscalData`, `clearFiscalDataConfirm`, `receiptAlreadyImported` ("Este cupom já foi importado"), `invalidChave` ("Chave de acesso inválida"), `receiptNotFound` ("Nota não encontrada na SEFAZ"), `pendingReceipts` ("Cupons pendentes").

## 12. Passo a passo de implementação

1. `pubspec.yaml`: adicionar `xml`; `flutter pub get`.
2. Migração v3 em `database_helper.dart` + modelos + `receipt_dao.dart` + `alias_dao.dart` + teste de migração.
3. `nfce_qr_parser.dart` + `nfce_uf_registry.dart` + testes com fixtures.
4. `nfce_client.dart` + `nfce_parser.dart` + `ParsedReceipt` + testes com fixture XML/HTML.
5. `receipt_import_service.dart` + providers (incl. fila offline) + testes unit.
6. UI: toggle na `ScannerScreen`, `ReceiptReviewScreen`, import com undo; widget tests.
7. l10n en/pt + `flutter gen-l10n`; atualizar READMEs (lib/screens, lib/services, lib/database, raiz) e AGENTS.md se necessário.
8. Gates: `dart format`, `dart analyze --fatal-infos --fatal-warnings`, `dart run custom_lint`, `flutter test --concurrency=2 test/`; branch `feat/nfce-receipt-reader`, PR, CI verde.

## 13. Riscos e decisões em aberto

- **HTML raspado quebra quando a SEFAZ muda o layout**: mitigar isolando o parser HTML em um único arquivo e cobrindo com teste de fixture; fallback: aceitar XML colado pelo usuário.
- Consulta pública fica no ar por ~180 dias após a emissão — cupons mais antigos podem não ser baixáveis; tratar `receiptNotFound` com mensagem clara.
- QR v1 vs v2 e variações por UF: o parser de QR aceita ambos e, se falhar, permite colar a chave de 44 dígitos manualmente.
- Notas em contingência podem não constar na consulta pública até a transmissão.
