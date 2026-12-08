# Proof-read — Plano de Leitor de Cupom Fiscal (NFC-e)

Alvo: `research/receipt-reader-plan.md` (Plano de Implementação — Leitor de Cupom Fiscal NFC-e via QR Code)
Repo: `/home/thiago/Projects/pantry_app` (Flutter, Android-only)
Data da revisão: 2026-06 (verificações web via busca: Portal Nacional NF-e/NFC-e, NT 2025.001, ENCAT, pub.dev, GitHub mobile_scanner)

## Veredicto: APPROVE WITH CHANGES

A arquitetura geral está correta e está alinhada às regras do repo (migração v3 como passo novo,
`source: 'manual'`, l10n en/pt, mocktail + sqflite_common_ffi, SnackbarHelper com undo, http.Client
injetável). Porém encontrei **lacunas factuais reais** (QR Code v3, captcha na consulta por chave,
CPF no próprio QR) e **pontos de design que precisam ser especificados** (normalização do alias,
scan_history, convenção de barcode manual). Lista abaixo.

## O que verifiquei e está CORRETO

- **Chave de acesso**: 44 dígitos = cUF(2, IBGE) + AAMM(4) + CNPJ(14) + mod(2 = 65) + série(3) +
  nNF(9) + tpEmis(1) + cNF(8) + cDV(1), DV módulo 11 (pesos 2..9 da direita para a esquerda).
  Confirmado no Manual de Padrões NFC-e (modelo 65 nas posições 21-22). UF = 2 primeiros dígitos. OK.
- **QR v1**: `?chNFe=<chave>&nVersao=100&tpAmb=..&cDest=..&dhEmi=..&vNF=..&vICMS=..&digVal=..&cIdToken=..&cHashQRCode=..` — OK.
- **QR v2 (NT 2015.002)**: `?p=<chave>|<versao=2>|<tpAmb>|<dia emisión>|<vNF>|<vICMS>|<digVal>|<cIdToken>|<cHashQRCode>` — ordem dos 9 campos confere com o manual do Portal Nacional. OK.
- **Consulta pública retorna HTML, não XML**: confirmado. O XML completo via SOAP (NFeDistribuicaoDFe)
  exige certificado digital do emitente; SP só oferece download de XML ao próprio emitente.
  Estratégia HTML-primário + XML-colado-secundário é sensata. OK (com o risco de scraping noted).
- **Prazo de disponibilidade**: ≥ 180 dias de dados completos (Ajuste SINIEF 19/16, cláusula 17ª);
  depois disso a consulta retorna dados parciais (número, data, CNPJ, valor, situação) pelo prazo
  decadencial. O "~180 dias" do plano está correto; complementar com "dados parciais depois".
- **nfce.encat.org existe** e é o portal nacional da NFC-e (ENCAT) com a tabela oficial de URLs de
  QR Code por UF — boa fonte para o `nfce_uf_registry.dart`.
- **Pacote `xml`**: v7.0.1 **já está no pubspec.lock como transitivo**, então adicionar `xml: ^7.0.0`
  como direto não muda a versão resolvida. API confirmada: `XmlDocument.parse`, `findAllElements`
  em XmlNode, XPath (XPath 3.1 via extensão no pacote). OK.
- **mobile_scanner 7.3**: `onDetect` entrega `BarcodeCapture`, `barcodes.first.rawValue`,
  `BarcodeFormat.qrCode` existe. OK.
- **Migração v3 vs regras "frozen"**: `database_helper.dart` manda "never edit shipped step; add a new
  one"; o plano adiciona `if (oldVersion < 3)` e sobe `_databaseVersion` para 3. Como o `onCreate`
  chama `_applyMigrations(db, 1, version)`, instalações novas também recebem o v3. OK.
- **Regras do AGENTS.md**: `source: 'manual'` (rule 3) OK; l10n em `app_en.arb`/`app_pt.arb` (rule 1)
  OK — os arquivos existem com esses nomes e o CI falha se `untranslated.json != {}`; testes em
  `test/unit` e `test/widget` com mocktail/sqflite_common_ffi (rule 2) OK — CI roda exatamente esses
  diretórios; SnackbarHelper + undo (rule 5) OK; sem log de PII (rule 6) — ver ressalva abaixo;
  READMEs/AGENTS.md atualizados (rule 7) mencionado no passo 7. OK.
- **CI**: `ci.yml` roda gen-l10n + check de untranslated, `gen_protos.sh` + `git diff` (plano não mexe
  em protos → sem drift), format/analyze/custom_lint e build APK. Gates do plano compatíveis.
- **http.Client injetável**: `OffApiClient` já usa o padrão `OffApiClient({http.Client? client})`;
  o plano deve seguir o mesmo para `NfceClient` (já previsto via mocktail). OK.

## Problemas encontrados (required changes)

### R1 — QR Code versão 3 (NT 2025.001) não consta do plano — BLOCKER de cobertura
NT 2025.001 (vigência a partir de 01/09/2025, adoção gradual por UF) criou o QR Code v3:
`?p=<chave>|<3>|<tpAmb>|<dia>|<vNF>|<tp_idDest>|<idDest>|<assinatura>` (assinatura só em contingência).
A chave continua sendo o 1º parâmetro, então a extração funciona, mas o plano precisa:
- declarar suporte a v1/v2/**v3** no `nfce_qr_parser.dart` (validar `versao ∈ {1,2,3}` no v2/v3;
  v1 usa `nVersao`);
- **LGPD**: v1 traz `cDest=<CPF>` e v3 traz `idDest=<CPF/CNPJ>` na própria URL. A regra "nunca logar
  a chave completa" não basta — **nunca logar a URL do QR completa**; logar só `chave.substring(0,8)…`
  e nunca extrair/logar `cDest`/`idDest`/`dest/CPF`.

### R2 — Consulta por chave-only exige CAPTCHA em vários estados; usar a URL do QR completa
Em SP (e outros), `ConsultaPublica.aspx` (chave digitada) exige "código da imagem" (captcha) —
inviável para HTTP automatizado. Já a consulta via QR Code completo
(`NFCeConsultaPublica/Paginas/ConsultaQRCode.aspx?chNFe=...&...&cHashQRCode=...` ou `?p=chave|2|...`)
não exige captcha. Portanto:
- o `NfceClient` deve receber e **reenviar a URL/consulta completa do QR** (todos os parâmetros),
  não só a chave; o endpoint por UF vem do `nfce_uf_registry.dart`;
- fallback: consulta só pela chave → tratar como "portal exige captcha" com mensagem clara ao usuário
  (e manter o fallback de XML colado / colar a chave manualmente).
- a lista de UFs do plano está incompleta: segundo o Portal Nacional, a SVRS atende (para serviços
  NF-e) AC, AL, AP, CE, DF, ES, PA, PB, PI, RJ, RN, RO, RR, SC, SE, TO — o conjunto específico de NFC-e
  por UF deve ser conferido na tabela oficial do ENCAT (nfce.encat.org), não hardcoded de memória.
  Ex.: RJ tem portal próprio (`www4.fazenda.rj.gov.br/consultaNFCe/QRCode`), SP usa
  `www.nfce.fazenda.sp.gov.br/NFCeConsultaPublica/...`. Tratar a URL SVRS do plano como "plausível,
  validar contra o ENCAT".

### R3 — Alias ("perguntar uma vez"): especificar normalização e casos de borda
Chave `UNIQUE(store_cnpj, cprod, description_norm)` é um bom design, mas o plano precisa especificar:
- `description_norm` = lowercase + colapsa espaços **+ remove acentos/pontuação** (senão "ARROZ TIPO 1"
  vs "ARROZ TIPO1" perguntam de novo — violaria "ask once" na prática);
- `cEAN = 'SEM GTIN'` deve ser tratado como "sem código de barras", nunca como barcode real;
- cprod pode ser reutilizado pela loja para produtos diferentes ao longo do tempo → upsert deve
  sobrescrever o alias (ON CONFLICT REPLACE) e o item já resolvido usa o alias vigente;
- lookup de cEAN no cache de produtos tem precedência sobre o alias (já previsto — manter).

### R4 — Scanner: não gravar a URL do QR no scan_history
No modo cupom, o `_onDetect` atual gravaria a URL inteira (com possível CPF) em `scan_history`.
Gravar somente a chave mascarada ou nada; o histórico de cupons vive na tabela `receipts`.

### R5 — Produtos manuais devem seguir a convenção existente
`Product` documenta que produtos manuais usam barcode sintético com prefixo `'manual-'`;
o plano deve criar produtos de cupom assim (e `source: 'manual'`), para não colidir com EANs reais.

### R6 — Qualidade de código exigida pelo repo (não bloqueia o plano, mas é gate)
- `very_good_analysis` inclui `public_member_api_docs`: **todos os membros públicos novos precisam de
  `///` doc comments** (estilo já usado no repo);
- regras estritas em `analysis_options.yaml` (ex.: `avoid_positional_boolean_parameters`,
  `prefer_final_locals`, `require_trailing_commas`, `use_super_parameters`) — o plano não menciona,
  mas o código novo tem que passar no `dart analyze --fatal-infos --fatal-warnings` + `custom_lint`;
- CI falha se `lib/l10n/untranslated.json != {}` → todas as chaves novas precisam de en **e** pt.

### R7 — Observações menores
- "180 dias": complementar que depois há dados parciais pelo prazo decadencial (R-refs acima).
- Nota em contingência offline pode levar até 24h para constar na consulta pública (manual NFC-e) —
  o plano já cobre "contingência", adicionar o prazo de 24h.
- Typo no §9: "dehein" → "nenhuma".
- `MobileScanner` no modo cupom: filtrar `barcode.format == BarcodeFormat.qrCode` no `onDetect`
  (o filtro via widget pode não existir na API 7.x — filtrar no callback, como o plano já sugere).

## Verificação de itens pedidos

| Item do plano | Resultado |
|---|---|
| Parse da chave (44 dígitos, mod-11, UF) | CORRETO (verificado no Manual NFC-e) |
| QR v1/v2 | CORRETO; **falta v3 (NT 2025.001)** — R1 |
| Endpoints SEFAZ por UF (SVRS vs portais próprios) | PARCIAL — lista SVRS incompleta, URLs devem vir do ENCAT; captcha na consulta por chave — R2 |
| Consulta pública HTML vs XML / SOAP com certificado | CORRETO |
| Estratégia HTML-primário + XML-colado | Razoável, manter com fallback de captcha — R2 |
| Migração v3 vs regras frozen-step | CORRETO (passo novo, version 2→3, onCreate cobre instalação nova) |
| Alias store_cnpj+cprod+desc normalizada ("ask once") | BOM, especificar normalização/upsert/SEM GTIN — R3 |
| Fila offline (pending_fetch + connectivity) | OK; não gravar URL do QR no scan_history — R4 |
| LGPD (dados locais, ignora dest/CPF, sem log da chave) | OK, mas estender para cDest/idDest na URL do QR — R1 |
| Lint/CI/testes factíveis (mocktail, sqflite_common_ffi, gen-l10n gate, custom_lint) | OK; exigir doc comments públicos — R6 |
| l10n en/pt | OK (app_en.arb/app_pt.arb existem; CI cobra untranslated.json) |
| mobile_scanner QR | OK (BarcodeCapture/rawValue/BarcodeFormat.qrCode na 7.x) |
| Regras do repo (doc comments, READMEs, sem segredos, http.Client injetável) | OK, com R4/R5/R6 |
| `xml: ^7.0.0` | OK — 7.0.1 já resolvido como transitivo, sem churn no lock |

## Veredicto final

**APPROVE WITH CHANGES** — nenhum blocker de arquitetura; implementar R1 (QR v3 + LGPD na URL),
R2 (URL completa do QR, registro por UF validado no ENCAT, fallback captcha), R3 (normalização do
alias), R4 (scan_history), R5 (barcode 'manual-'), R6 (doc comments/lint) e as correções menores de R7.
