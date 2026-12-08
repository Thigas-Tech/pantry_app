# Plano de Implementação — Estratégia de Logging e Registro de Erros anexável a feedback in-app

**Projeto:** Pantry App (Flutter, Android-only, offline-first) — `/home/thiago/Projects/pantry_app`
**Objetivo:** projeto técnico detalhado de uma estratégia de logging estruturado + captura de erros que possa ser anexada a relatórios de feedback iniciados pelo usuário, **sem segredos** e **com consentimento LGPD**.
**Restrições do repo (AGENTS.md):** nunca logar segredos ou PII; l10n via ARB (`app_pt.arb`/`app_en.arb`); testes obrigatórios (mocktail + sqflite_common_ffi); lint maximalista (`very_good_analysis` + strict-cast/inference/raw-types + `custom_lint`/`riverpod_lint`) — nada pode ser enfraquecido; sem emoji; branch + PR, nunca commit direto na `main`.

---

## 1. Estado atual do código (ponto de partida)

| Item | Estado atual |
|---|---|
| `lib/utils/logger.dart` | Ring buffer em memória `logBuffer` (máx. 50 linhas, só W/E), `logMessage/logInfo/logWarning/logError` via `dart:developer`. Não estruturado (só strings). |
| `lib/main.dart` | **Sem** `FlutterError.onError` nem `PlatformDispatcher.onError`; só try/catch no startup. Erros não tratados em release ficam invisíveis. |
| Feedback | Tabela `feedback_queue` (schema v4) + `FeedbackQueueDao` + `FeedbackReport` com campo `diagnostics TEXT` (opt-in) — entrega prevista como issue pré-preenchida no GitHub (label `bug`/`enhancement`/`from-app`). A UI do formulário ainda não existe. |
| Rede | `off_api_client.dart` já loga status HTTP (ex.: `OFF lookup for $barcode returned 404`, `429`) — **bom** (só status, sem body) — mas `off_submit_service.dart` loga busca com texto livre do usuário (`OFF search for '$query'`) — **risco de PII** a tratar. |
| Segredos | `OFF_USER_ID`/`OFF_PASSWORD` lidos de variáveis de ambiente, nunca hardcoded — precedente a seguir (ex.: um futuro DSN). |
| Dependências úteis já presentes | `package_info_plus`, `device_info_plus`, `path_provider`, `shared_preferences`, `http`, `sqflite`. **Nenhuma dependência nova é necessária.** |

Conclusão: a base existe (ring buffer + fila de feedback), mas faltam captura global de erros, estrutura, breadcrumbs, redactação, persistência com rotação e o bundle de diagnósticos com consentimento.

---

## 2. Objetivos e princípios de projeto

1. **Privacy by design / LGPD:** nada é enviado automaticamente. A coleta local é mínima e sanitizada; o anexo do relatório só ocorre com **opt-in explícito por envio**, com **pré-visualização** do conteúdo antes de enviar.
2. **Sem segredos no repo:** nenhum DSN, token, chave ou credencial em código, assets ou commits. Se um dia houver serviço externo, a credencial entra só via `--dart-define`/segredo de CI (padrão já usado para `OFF_USER_ID`/`OFF_PASSWORD`).
3. **Offline-first:** o log e o relatório ficam no dispositivo (fila local) até a entrega; o app funciona 100% sem rede.
4. **Diagnosticável em release:** em release não há `print` visível; toda captura é in-app.
5. **Mínimo existencial:** ring buffer limitado, arquivo com rotação e limite de tamanho, mensagens truncadas.

---

## 3. Arquitetura proposta

### 3.1 Camada única de logging estruturado (`lib/utils/logger.dart`, refatorado)

Substituir o buffer de strings por entradas estruturadas:

```dart
enum LogLevel { debug, info, warning, error, fatal }

class LogEntry {
  final DateTime timestamp;
  final LogLevel level;
  final String tag;        // ex.: 'db', 'network', 'nav', 'lifecycle', 'crash'
  final String message;    // já redactada e truncada
  final String? error;     // toString() do erro, sanitizado
  final String? stackTrace; // truncado
}
```

- API: `logDebug/logInfo/logWarning/logError/logFatal(message, {tag, error, stackTrace})`.
- Toda mensagem passa por `redact()` (seção 5) e é truncada (máx. ~500 caracteres por campo).
- `dart:developer.log` continua como sink de console (níveis 500/800/900/1000/1200); em debug tudo aparece, em release só `warning`+ (via `kDebugMode`).
- **Nunca** logar: credenciais, tokens, DSNs, conteúdo de corpos de resposta HTTP, texto livre digitado pelo usuário (busca), nomes de itens da despensa, fotos.

### 3.2 Ring buffer em memória + breadcrumbs (`lib/services/diagnostics_service.dart`, novo)

- Ring buffer de `LogEntry` com **cap de 200 entradas** (ampliar dos 50 atuais; cobre erros + contexto).
- Fila separada de **breadcrumbs** (cap 100): navegação, operações de DB (tabela + operação + duração em ms, sem valores), chamadas de rede (método + path + status HTTP, sem body/headers), eventos de ciclo de vida, alterações de tema/locale, conectividade on/off.
- Tudo em memória, volátil por design; persistência opcional em arquivo (seção 4).

### 3.3 Captura global de erros (`lib/main.dart`)

```dart
FlutterError.onError = (details) {
  FlutterError.presentError(details); // mantém console/logcat
  logFatal('FlutterError', tag: 'crash',
    error: details.exception, stackTrace: details.stack);
};
PlatformDispatcher.instance.onError = (error, stack) {
  logFatal('Unhandled async/platform error', tag: 'crash',
    error: error, stackTrace: stack);
  return true; // tratado
};
runZonedGuarded(() async { ...corpo atual do main... }, (e, s) {
  logFatal('Zone error', tag: 'crash', error: e, stackTrace: s);
});
```

Notas de pesquisa: `FlutterError.onError` cobre erros em callbacks do framework (build/layout/paint/gesture); `PlatformDispatcher.instance.onError` cobre erros fora dos callbacks (awaits sem try, platform channels — ex.: `invokeMethod` **não** vai para `FlutterError.onError`). Em Flutter 3.x o `PlatformDispatcher.onError` da zona raiz já cobre a maioria dos casos; `runZonedGuarded` fica como rede de segurança para zonas filhas/timers. No Android (API 16+) um app não consegue ler o logcat de outros apps, então a captura in-app é a única via confiável em release.

- `AppLifecycleListener` (ou `WidgetsBindingObserver`) registra transições de estado (`resumed/paused/inactive/hidden/detached`) como breadcrumbs e faz flush do log de arquivo em `paused`/`hidden`.

### 3.4 Breadcrumbs automáticos

- **Navegação:** `NavigatorObserver` customizado em `app.dart` (`navigatorObservers`), registrando `push/pop/replace` com o **nome da rota** (nunca argumentos de rota, que podem conter dados do usuário).
- **Banco de dados:** wrapper nos DAOs (ou ponto único em `database_helper.dart`) logando `db.<tabela>.<op> ok/erro em Xms` — sem linhas, sem valores, sem WHERE com dados.
- **Rede:** em `off_api_client.dart`/`off_submit_service.dart`, logar apenas `GET /api/v3/product/<barcode> -> 200 (123ms)`; **nunca** body, headers de auth, query de busca em texto livre; o texto livre da busca deve ser redactado/truncado ou omitido.
- **Conectividade:** `connectivity_provider` já existe — registrar mudanças `online/offline`.

---

## 4. Persistência opcional em arquivo (com rotação)

- Diretório: `getApplicationDocumentsDirectory()/logs/` (já há `path_provider` no pubspec).
- Arquivo ativo: `pantry_app.log` (linhas JSON, uma por evento); **cap de 512 KB**; ao exceder, rotaciona para `pantry_app.log.1`, `pantry_app.log.2` (máx. 3 arquivos, o mais antigo é descartado). Total máx. ~1,5 MB.
- Escrita enfileirada (fila assíncrona) para não travar a UI; flush garantido em `AppLifecycleListener` (`paused`/`hidden`/`detached`).
- O arquivo local **nunca sai do dispositivo sozinho**; só entra no bundle de feedback se o usuário marcar o opt-in (e só as últimas N linhas, ex.: 150).
- Em debug, o arquivo pode ser desligado para não poluir; em release, liga por padrão com as mesmas redactações.

---

## 5. Regras de redactação de PII e segredos (`lib/utils/log_redactor.dart`, novo)

Aplicadas a **toda** mensagem antes de entrar no buffer/arquivo:

1. Padrões regex substituídos por `[REDACTED]`:
   - e-mails, telefones BR (`(xx) xxxxx-xxxx`), CPF (`xxx.xxx.xxx-xx`), CNPJ, cartões (16 dígitos), CEP;
   - tokens/segredos: `password=...`, `token=...`, `Bearer ...`, `authorization: ...`, valores de `OFF_USER_ID`/`OFF_PASSWORD`, qualquer DSN.
2. Chaves proibidas: nunca logar valores de `SharedPreferences` de credenciais; nunca logar `Authorization`/`Cookie`.
3. Texto livre do usuário (campo de busca): ou não logar, ou truncar a 40 chars e aplicar regex de PII.
4. Stack traces: manter, mas truncar (ex.: 30 linhas) e remover paths absolutos da máquina de build (`/home/...`, `C:\...`) substituindo por `~`.
5. Barcode de produto **pode** ser logado (identifica produto, não pessoa) — útil para diagnosticar OFF; nomes de produtos digitados pelo usuário **não** (podem conter dados pessoais).
6. Auditoria: teste unitário com lista de strings "iscas" (CPF, e-mail, senha, token) garantindo que todas saem redactadas.

---

## 6. Bundle de diagnósticos anexável ao feedback (`lib/services/diagnostics_bundle.dart`, novo)

Montado **somente no momento do envio**, somente com opt-in, e exibido ao usuário antes de confirmar:

**Incluir:**
- App: `version+build` (`package_info_plus`), `packageName`, build number.
- OS: `AndroidDeviceInfo.version.release` (ex.: "15"), `version.sdkInt` (API level).
- Dispositivo: `manufacturer` + `model` + `brand` (ex.: "Samsung Galaxy S23") — **nunca** IMEI, número de série, `androidId`, Advertising ID (GAID), MAC, IP.
- Locale do app (`pt`/`en`/system) e tema (light/dark/system).
- Estado do ciclo de vida no momento do relatório; conectividade atual.
- Versão do schema do banco (`DatabaseHelper` version, ex.: 4) e contagens agregadas (nº de despensas, itens, listas — números, não conteúdo).
- Últimas ~100 entradas do ring buffer + últimos ~50 breadcrumbs (já redactados).
- Erros capturados na sessão (mensagem + stack truncado + timestamp).
- Últimas ~150 linhas do arquivo de log, se existir.

**Nunca incluir:** IMEI/serial/androidId/GAID/MAC/IP, tokens, credenciais, DSN, conteúdo do banco (nomes de produtos, lojas, preços com contexto pessoal), fotos/imagens, texto digitado pelo usuário, localização precisa.

Formato: texto estruturado (seções com cabeçalho) dentro do campo `diagnostics` do `FeedbackReport` — legível numa issue do GitHub; truncar o bundle total (ex.: 40 KB) para não estourar limites de URL da issue pré-preenchida.

---

## 7. Consentimento LGPD e fluxo de feedback

Base legal e abordagem: coleta mínima local para diagnóstico (interesse legítimo, art. 7º IX, com transparência), **envio apenas com consentimento específico, livre e informado (art. 7º I)**, com direito de revogar a qualquer momento (art. 8º §5º) e transparência sobre o que é coletado (art. 6º III, art. 9º).

Fluxo proposto:
1. Formulário in-app (tipo: bug/feature/outro; título mín. 5; descrição mín. 10) — gravar na `feedback_queue` (já existe).
2. Toggle **"Anexar diagnósticos" — padrão DESLIGADO** por envio. Preferência persistida em `SharedPreferences` (`SettingsKeys.diagnosticsAttachDefault`, padrão `false`).
3. Botão **"Visualizar o que será enviado"**: sheet rolável mostrando o bundle exato (seção 6) — transparência antes do envio.
4. Ao confirmar, montar o bundle, gravar em `FeedbackReport.diagnostics` e enfileirar; entrega como issue pré-preenchida no GitHub (fluxo já previsto no modelo), com status `pending/sent/failed` e contador de tentativas.
5. **Revogação:** em Configurações, opção "Não anexar diagnósticos" + "Excluir relatórios pendentes com diagnósticos" (apaga `diagnostics` ou a linha da fila). Texto em pt/en nos ARB explicando exatamente quais dados vão e quais nunca vão.
6. Play Store Data safety: declarar coleta de "diagnostics" apenas sob opt-in.

---

## 8. Discussão: sentry_flutter (opt-in crash reporting) — recomendação

**Prós:** captura automática de crashes com symbolication, breadcrumbs automáticos (navegação, toques, rede), agrupamento por release, sessions.
**Contras para este projeto:**
- O **DSN é um segredo** e nunca pode ficar no repo — exigiria `--dart-define`/segredo de CI em todos os builds (padrão viável, mas adiciona atrito operacional a cada build local/CI).
- App **offline-first sem backend próprio**: enviar dados a terceiro (Sentry, servidores nos EUA) é um compartilhamento que precisa de base legal, transparência na política de privacidade e cobertura de transferência internacional (art. 33 LGPD).
- Para um app pequeno sem equipe de plantão, **issues no GitHub + bundle local sob consentimento cobre o mesmo valor** sem telemetria contínua.

**Recomendação: NÃO adicionar `sentry_flutter` agora.** Manter a arquitetura 100% local. Se no futuro for necessário, integrar como um "sink" opcional do `DiagnosticsService`: DSN apenas via `--dart-define` (nunca no código), `SentryFlutter.init` só após opt-in do usuário nas configurações, `beforeSend` aplicando as mesmas regras de redactação, desabilitado por padrão. A separação em camadas (seção 3) já deixa essa porta aberta.

---

## 9. Plano de implementação por fases

| Fase | Entrega | Arquivos |
|---|---|---|
| 1 | Logger estruturado + redator de PII/segredos + testes com iscas | `lib/utils/logger.dart` (refatorar), `lib/utils/log_redactor.dart` (novo), `test/unit/log_redactor_test.dart`, `test/unit/logger_test.dart` |
| 2 | Captura global de erros + lifecycle | `lib/main.dart` (`FlutterError.onError`, `PlatformDispatcher.onError`, `runZonedGuarded`), `lib/app.dart` (`AppLifecycleListener`) |
| 3 | DiagnosticsService (ring buffer 200 + breadcrumbs 100 + provider Riverpod) | `lib/services/diagnostics_service.dart`, `lib/providers/diagnostics_provider.dart`, testes |
| 4 | Log em arquivo com rotação (512 KB x 3) + flush no lifecycle | `lib/services/log_file_writer.dart`, testes com `path_provider_platform_interface` |
| 5 | Breadcrumbs: `NavigatorObserver` (nomes de rota), ganchos de DB (op+duração), rede (método+path+status), conectividade | `lib/app.dart`, `lib/database/database_helper.dart`, `lib/services/off_api_client.dart`, `lib/providers/connectivity_provider.dart` |
| 6 | Bundle de diagnósticos (package_info_plus + device_info_plus, allowlist explícita) | `lib/services/diagnostics_bundle.dart`, testes |
| 7 | UI do formulário de feedback + toggle opt-in + preview + ARB pt/en | `lib/screens/feedback_screen.dart` (novo), `lib/providers/settings_provider.dart` (chaves de consentimento), `lib/l10n/app_pt.arb`, `app_en.arb` |
| 8 | Testes de widget do formulário e da fila; gates | `test/widget/feedback_screen_test.dart`, `test/unit/feedback_queue_dao_test.dart` |

Quality gates em todas as fases: `dart format`, `dart analyze --fatal-infos --fatal-warnings`, `dart run custom_lint`, `flutter test --concurrency=2 test/` — nada do `analysis_options.yaml` pode ser enfraquecido.

---

## 10. Checklist de conformidade (resumo executivo)

- [ ] Ring buffer limitado (200) + arquivo com rotação (512 KB x 3), tudo truncado.
- [ ] `FlutterError.onError` + `PlatformDispatcher.onError` + zona — erros de release visíveis.
- [ ] Breadcrumbs: navegação (rotas), DB (op+ms), rede (método+path+status), lifecycle, conectividade — sem bodies/PII.
- [ ] Redactação obrigatória: e-mail, CPF, telefone, cartão, tokens, credenciais, texto livre; stack sem paths absolutos.
- [ ] Bundle: versão+build, OS/API, modelo+fabricante, locale, tema, contagens agregadas, logs recentes — **nunca** IMEI/serial/androidId/GAID/MAC/IP/conteúdo do banco/fotos.
- [ ] Consentimento LGPD: opt-in por envio, padrão off, preview antes de enviar, revogação a qualquer momento, texto transparente nos ARB.
- [ ] Sem segredos no repo (DSN/credenciais só via `--dart-define`/CI, se um dia houver serviço externo).
- [ ] Sentry: não recomendado agora; porta opcional futura via sink do DiagnosticsService.
