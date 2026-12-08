# Plano de Implementação — Feedback In-App (Pantry App)

> Plano apenas — nenhuma alteração no repositório foi feita por este documento.
> Escrito em português; termos técnicos em inglês quando consagrados (ex.: `url_launcher`, ARB).

## 1. Objetivo e princípios

Permitir que o usuário envie **relatos de bug** e **pedidos de funcionalidades** ao desenvolvedor diretamente de dentro do app, obedecendo a três princípios não negociáveis:

1. **Zero segredos no app.** Nenhum token, PAT, chave de API, URL de proxy ou credencial embarcado no código ou em assets. A entrega acontece abrindo uma URL pré-preenchida no navegador/GitHub (o próprio usuário, autenticado no GitHub, cria a issue), com fallback `mailto:`.
2. **Conformidade com a LGPD (Lei 13.709/2018).** Envio sempre voluntário e transparente; minimização de dados; diagnósticos só com consentimento explícito (opt-in); nada de PII nos logs; política de privacidade publicada; retenção definida; canal para o usuário exercer direitos (ex.: exclusão).
3. **Offline-first.** Se não houver internet ou o lançamento da URL falhar, o relato fica enfileirado localmente (tabela `feedback_queue`, esquema v4 já existente) e é reenviado quando a conectividade voltar.

Premissa externa: a **carga de diagnósticos** (versão do app, SO, dispositivo, logs recentes) é montada por uma estratégia de logging separada; este plano trata apenas de transportar uma string `diagnostics` opcional, já pronta, mediante toggle de consentimento do usuário.

## 2. Estado atual do repositório (base para o plano)

- Repositório GitHub: `Thigas-Tech/pantry_app` → URL base de nova issue: `https://github.com/Thigas-Tech/pantry_app/issues/new`.
- `pubspec.yaml` já contém `url_launcher: ^6.3.1`, `device_info_plus: ^11.0.0`, `package_info_plus: ^8.0.0`, `http`, `sqflite`, `flutter_riverpod`, `internet_connection_checker`, `shared_preferences`. **Nenhuma dependência nova é necessária.**
- `android/app/src/main/AndroidManifest.xml` já declara `<queries>` com `android.intent.action.VIEW` para os esquemas `https` e `mailto` (visibilidade de pacotes no Android 11+) e `allowBackup="false`. Será apenas conferido/reaffirmado.
- `lib/database/database_helper.dart` está na **versão de esquema 4**, e a migração v4 **já cria a tabela `feedback_queue`** (id, type, title, description, diagnostics, status, attempts, created_at). Existem ainda `lib/models/feedback_report.dart` e `lib/database/feedback_queue_dao.dart` (órfãos após a remoção em `83885bce4`). Ou seja: **não é preciso migração nova (v5)** — basta reaproveitar o esquema v4 existente.
- `lib/utils/logger.dart` mantém um ring buffer em memória (`logBuffer`, máx. 50 entradas, só W/E) que pode alimentar o payload de diagnósticos; nada de segredos/PII é logado (regra do AGENTS.md).
- `lib/providers/connectivity_provider.dart` oferece `connectivityProvider` (stream) e `isOnlineProvider` (one-shot) — usados para decidir enfileirar vs. entregar.
- `lib/screens/settings_screen.dart` é o ponto de entrada (lista de `ListTile`s).
- `lib/utils/snackbar_helper.dart` centraliza snackbars (regra do AGENTS.md).
- L10n: `lib/l10n/app_en.arb` (template) + `app_pt.arb`; `flutter gen-l10n`; CI falha se `lib/l10n/untranslated.json` não for `{}`. Todas as strings visíveis vão para ARB; **sem emoji**.
- Qualidade: `analysis_options.yaml` maximal (very_good_analysis + strict-cast/inference/raw-types + custom_lint + riverpod_lint); hooks de pre-commit/pre-push rodam `dart format`, `dart analyze --fatal-infos --fatal-warnings`, `custom_lint` e `flutter test`. Todos os membros públicos precisam de doc comments. Testes com `mocktail` (unit, em `test/unit`) e `sqflite_common_ffi` (DB).
- Histórico: o commit `83885bce4` removeu a abordagem antiga baseada em proxy Firebase + PAT do GitHub (que exigia plano Blaze). Este plano **não revive proxy nem token** — é propositalmente sem servidor.

## 3. Arquitetura da solução (sem servidor, sem segredos)

Fluxo de alto nível:

```
Usuário preenche o formulário (tipo, título, descrição, toggle de anexo)
        │
        ▼
[online?] ──não──► enfileira em feedback_queue (status='pending')
        │sim                │
        ▼                   │ (flush automático ao reconectar / no app start / manual)
monta URL pré-preenchida   │
   │                      ▼
   ├─► GitHub issues/new?template=...&title=...&body=...  (url_launcher, LaunchMode.externalApplication)
   │         │ sucesso? marca 'sent' e apaga a linha : enfileira
   │         ▼ falha (sem navegador/app)
   └─► fallback mailto: (url_launcher) ──► mesmo tratamento
                 │
                 ▼ falha total
           permanece 'pending' (retry com backoff, dead-letter após N tentativas)
```

Componentes novos (todos em `lib/`):

| Arquivo | Papel |
|---|---|
| `lib/config.dart` (novo, só valores públicos) | Constantes: `githubOwner`, `githubRepo`, `feedbackEmail`, URLs base. |
| `lib/models/feedback_report.dart` | Reaproveitar o modelo existente (type/title/description/diagnostics/status/attempts/createdAt + `label`). |
| `lib/database/feedback_queue_dao.dart` | Reaproveitar/estender o DAO órfão (enqueue, pending, markSent, markFailed, delete, count). |
| `lib/services/feedback_service.dart` | Núcleo: monta a URL do GitHub, monta o `mailto:`, chama `url_launcher` (via abstração injetável), enfileira quando offline/falha, faz flush da fila com backoff. |
| `lib/providers/feedback_provider.dart` | Providers Riverpod: `feedbackServiceProvider`, `pendingFeedbackCountProvider`, `flushFeedbackQueueProvider`. |
| `lib/screens/feedback_screen.dart` | Formulário (tipo, título, descrição, toggle "incluir diagnósticos", botão enviar). |
| `lib/screens/settings_screen.dart` (editar) | Tile "Enviar feedback" + tile condicional de pendências com botão "Tentar novamente". |
| `lib/l10n/app_en.arb`, `lib/l10n/app_pt.arb` | Chaves novas en+pt; rodar `flutter gen-l10n`. |
| `android/app/src/main/AndroidManifest.xml` (conferir) | `<queries>` https + mailto já existem. |
| `.github/ISSUE_TEMPLATE/bug_report.yml`, `feature_request.yml` | Issue forms com `labels:` no frontmatter (aplicados pelo GitHub automaticamente, sem permissão do usuário) e campos pré-preenchíveis via query params. |

## 4. Detalhamento do canal principal: issue pré-preenchida no GitHub

Montar a URI (exemplo):

```
https://github.com/Thigas-Tech/pantry_app/issues/new
  ?template=bug_report.yml
  &title=<título>
  &body=<corpo pré-preenchido>
```

- Abrir com `url_launcher.launchUrl(uri, mode: LaunchMode.externalApplication)` — o navegador/GitHub abre fora do app.
- **Parâmetros suportados** (docs do GitHub): `title`, `body`, `labels`, `template`, `assignees`, `milestone`, `projects`.
- **Cuidado com `labels`:** o GitHub exige que quem abre o link tenha permissão para aplicar labels; para usuários comuns isso pode resultar em 404. **Mitigação:** aplicar os labels via campo `labels:` no YAML do issue form (`template=`), que o GitHub aplica sozinho ao criar a issue — sem depender de permissão do usuário. Não usar `labels=` na query string.
- **Cuidado com tamanho:** URLs muito longas retornam **414 URI Too Long**. **Mitigação:** truncar `body` (ex.: 6.000 caracteres) e, se o diagnóstico for grande, incluir só um resumo no corpo e orientar o usuário a colar o restante; nunca quebrar a URL silenciosamente.
- Codificar tudo com `Uri(queryParameters: ...)` (nunca concatenar string manualmente).
- `canLaunchUrl` pode retornar falso mesmo quando o launch funcionaria; **preferir tentar `launchUrl` e tratar a exceção** (fallback mailto → fila).
- O corpo pré-preenchido segue o modelo: resumo do tipo, descrição e bloco opcional `Diagnóstico` (só se o toggle estiver ligado), mais a nota de que o usuário pode remover dados antes de enviar. O usuário sempre revê e confirma no GitHub — **consentimento em duas etapas**.

## 5. Fallback: mailto

Se o launch https falhar (ex.: sem navegador/conta GitHub):

```
mailto:<feedbackEmail>?subject=<tipo>: <título>&body=<descrição + diagnóstico opcional>
```

- Codificar com `Uri.encodeComponent` / `queryParameters` (RFC 6068); clientes de e-mail variam no suporte — manter corpo em texto plano, sem HTML.
- Mesma política de fila: se o launch do mailto também falhar, enfileirar.

## 6. Fila offline (outbox) — esquema v4 existente

A tabela `feedback_queue` (já no esquema v4, presente em `DatabaseHelper._applyMigrations`) tem: `id`, `type`, `title`, `description`, `diagnostics`, `status` (`pending`/`sent`/`failed`), `attempts`, `created_at`. **Nenhuma migração nova é necessária** — reaproveitar como está. Se no futuro forem necessários ajustes, criar v5 (nunca editar v4).

DAO (`FeedbackQueueDao`, já existente — reaproveitar e completar):

- `enqueue(db, report)` → insere com `status='pending'`, `attempts=0`.
- `pending(db)` → lista pendentes, mais antigo primeiro.
- `markSent(db, id)` / `markFailed(db, id)` (incrementa `attempts`) / `delete(db, id)` / `countPending(db)`.

Serviço (`FeedbackService`):

1. `submit(report)`: se `isOnlineProvider` → tenta entregar (GitHub URL → mailto); sucesso = `markSent` + apagar a linha (retenção mínima: após a entrega, o relato sai do dispositivo); falha = enfileirar/atualizar fila.
2. Se offline → `enqueue` e avisar o usuário ("salvo; será enviado quando houver internet").
3. `flushQueue()`: itera pendentes em ordem, tenta entregar cada um; aplica **backoff exponencial com jitter** entre tentativas (ex.: 1min, 5min, 30min, 2h); após **N=5 falhas** marca `status='failed'` (dead-letter) e mostra o tile de pendências com "Tentar novamente"; nunca perde dados silenciosamente.
4. Gatilhos de flush: (a) `connectivityProvider` ao voltar para `true`; (b) na inicialização do app (ex.: no `pantry_shell`/startup, como fazia o código antigo); (c) botão manual na Settings.
5. Toda transição logada com `logInfo`/`logWarning` (sem PII).

## 7. UX — fluxo detalhado e entrada na Settings

Tela `FeedbackScreen` (nova rota a partir da Settings):

1. AppBar "Enviar feedback".
2. Seletor de tipo: **Bug** / **Funcionalidade** / **Outro** (enum `FeedbackType { bug, feature, other }`, mapeando para `template=bug_report.yml|feature_request.yml` e assunto do mailto).
3. Campo título (mín. 5 caracteres) e campo descrição (mín. 10 caracteres), com validação de `Form`.
4. Toggle **"Incluir diagnósticos (versão do app, sistema, logs recentes)"** — **desligado por padrão** (opt-in, LGPD). Ao ligar, texto auxiliar explica exatamente o que é enviado e que o usuário pode revisar/remover no GitHub/e-mail antes de confirmar. O payload vem pronto da estratégia de logging separada; aqui só anexamos a string.
5. Botão "Enviar": mostra indicador de progresso; ao concluir:
   - sucesso → snackbar "Abrindo o GitHub para você concluir o envio..." (`SnackbarHelper`) e volta à tela anterior;
   - offline → snackbar "Sem internet: relato salvo e será enviado automaticamente";
   - falha total → snackbar de erro + o item fica na fila.
6. Após o envio, opção de limpar o formulário.

Na `SettingsScreen` (após "Novidades"):

- `ListTile` com ícone `Icons.bug_report_outlined`, título `l10n.sendFeedback`, que navega para `FeedbackScreen`.
- Se `pendingFeedbackCountProvider > 0`: tile adicional com contador `l10n.pendingFeedback(count)` (plural ICU) e botão "Tentar agora" que chama `flushQueue()` e mostra o resultado via `SnackbarHelper`.

## 8. Diagnósticos com opt-in (LGPD)

- O toggle de diagnósticos é **opt-in por envio** (não um consentimento global permanente), padrão OFF.
- O payload (fornecido pela estratégia de logging separada) deve conter no máximo: versão do app (`package_info_plus`: version+build), versão do Android, modelo do dispositivo (`device_info_plus`) e as últimas linhas do `logBuffer` (já sem PII/segredos por construção).
- Nunca incluir: e-mail, nome, IDs de inventário, nomes de produtos, conteúdo da despensa, localização, fotos. O app não coleta esses dados para feedback.
- O texto do toggle deixa explícito que issues no GitHub são **públicas** e que o usuário deve remover dados pessoais antes de enviar.

## 9. Conformidade LGPD — checklist a implementar

- **Base legal:** art. 7.º, I (consentimento) para o envio do relato e para o anexo de diagnósticos; o envio é iniciado pelo usuário e o consentimento é a base mais adequada e transparente.
- **Minimização (art. 6.º, III):** só título + descrição + diagnósticos opcionais; nada mais é coletado para feedback.
- **Transparência (art. 6.º, VI; art. 9.º):** política de privacidade em português dentro do app (link na Settings) e na página do app na Play Store; a política declara que relatos são públicos no GitHub (terceiro), que o e-mail de contato é usado só para retorno e que o app não coleta dados de uso/telemetria.
- **Direitos do titular (art. 17–22):** a política publica o e-mail de contato do controlador (encarregado); o desenvolvedor se compromete a atender pedidos de acesso/correção/exclusão (ex.: editar/excluir a issue no GitHub a pedido).
- **Segurança (art. 46):** `allowBackup=false` (já), sem segredos no app, logs sem PII (já), fila local apagada após entrega.
- **Retenção:** itens da fila são apagados após entrega bem-sucedida; itens `failed` ficam até o usuário decidir (tentar novamente ou excluir) — informar isso na UI.
- **Menores (art. 14):** a política informa que o app não é direcionado a menores e que relatos enviados por menores podem ser removidos a pedido.
- **Play Store Data safety:** declarar que o app **não coleta nem compartilha dados** (o conteúdo do feedback é iniciado pelo usuário e enviado a um terceiro público sob controle do usuário).
- **Sanções (art. 52):** infrações podem gerar multa de até 2% do faturamento no Brasil (teto de R$ 50 milhões por infração) — reforça a necessidade de não coletar PII.
- **ANPD / papéis:** registrar o tratamento no inventário interno — o desenvolvedor é o controlador; o GitHub atua como terceiro conforme seus próprios termos.

## 10. L10n (en + pt)

- Todas as strings novas vão para `lib/l10n/app_en.arb` (template) e `lib/l10n/app_pt.arb`, sem emoji, com placeholders ICU quando houver parâmetros (ex.: `pendingFeedback` com ICU plural: "{count, plural, =1{1 relato pendente} other{{count} relatos pendentes}}").
- Chaves previstas: `sendFeedback`, `feedbackTitle`, `feedbackType`, `feedbackTypeBug`, `feedbackTypeFeature`, `feedbackTypeOther`, `feedbackTitleLabel`, `feedbackDescriptionLabel`, `feedbackIncludeDiagnostics`, `feedbackIncludeDiagnosticsSubtitle`, `feedbackSend`, `feedbackSending`, `feedbackSavedOffline`, `feedbackOpenedGitHub`, `feedbackError`, `pendingFeedback`, `retryNow`, `feedbackPrivacyNote` etc.
- Rodar `flutter gen-l10n`; o CI já falha se `untranslated.json` não for `{}` — garante paridade en/pt.

## 11. AndroidManifest

- Já existe `<queries>` com `VIEW` + `https` e `VIEW` + `mailto` — **manter e apenas conferir** nos testes (visibilidade de pacotes no Android 11+/API 30). Nenhum permission novo é necessário (`INTERNET` já existe).

## 12. Testes

- **Unit (`test/unit/`)**: `feedback_service_test.dart` com `mocktail` — mock do launcher de URL (via abstração injetável, ex.: interface `FeedbackLauncher`) e mock do DAO/DB com `sqflite_common_ffi`; cobrir: montagem correta da URL (template/title/body, encoding, truncamento), fallback mailto, enfileirar quando offline, flush com backoff, dead-letter após N falhas, marcação `sent` e deleção. `feedback_queue_dao_test.dart` com `sqflite_common_ffi` (CRUD + ordenação + count).
- **Widget (`test/widget/`)**: `feedback_screen_test.dart` (validação de campos, toggle de diagnósticos padrão OFF, fluxo de envio com serviço mockado) e atualização do teste de Settings (tile "Enviar feedback" presente; tile de pendências aparece quando há itens).
- **Integração (`integration_test/`)**: fluxo ponta a ponta no emulador (Settings → Enviar feedback → preencher → enviar offline → verificar fila → reconectar → flush) via `tool/e2e_emulator.sh`.
- **L10n**: `l10n_coverage_test.dart` já existente cobre paridade de chaves.

## 13. Lint / CI / qualidade

- `dart format` (page width 80), `dart analyze --fatal-infos --fatal-warnings`, `dart run custom_lint` (riverpod_lint) — todos no pre-commit.
- Doc comments em **todos** os membros públicos.
- Sem emoji em código, ARB, docs e commits; sem `print` (usar `logInfo`); sem PII/segredos nos logs.
- Branch `feat/in-app-feedback` a partir de `main`, PR com CI verde, squash-merge (fluxo do AGENTS.md).
- Atualizar `README.md`, `CHANGELOG.md` e `USER_CHANGELOG*.md` conforme AGENTS.md.

## 14. Lado do repositório GitHub (sem código no app)

- Criar `.github/ISSUE_TEMPLATE/bug_report.yml` e `feature_request.yml` (issue forms YAML) com `labels:` (ex.: `bug`, `enhancement`, `from-app`) no frontmatter — aplicados automaticamente pelo GitHub, sem depender de permissão do usuário no link.
- Opcional: `.github/ISSUE_TEMPLATE/config.yml` com `contact_links` (e-mail de privacidade/LGPD).
- README do repo: seção curta "Como enviar feedback pelo app" informando que issues são públicas.
- Política de privacidade (`PRIVACY_POLICY.md` no repo + link na Play Store e na Settings do app).

## 15. Ordem de implementação sugerida

1. `.github/ISSUE_TEMPLATE/*.yml` + `PRIVACY_POLICY.md` + README (lado do repo).
2. `lib/config.dart` (constantes públicas) + reaproveitar `FeedbackReport`/`FeedbackQueueDao` (completar métodos).
3. `lib/services/feedback_service.dart` + `lib/providers/feedback_provider.dart`.
4. `lib/screens/feedback_screen.dart` + entrada na `settings_screen.dart`.
5. ARB en/pt + `flutter gen-l10n`.
6. Testes unit/widget/integration.
7. Conferir AndroidManifest; docs (README/CHANGELOG); PR + CI.

## 16. Riscos e mitigações

| Risco | Mitigação |
|---|---|
| URL acima do limite do GitHub (414) | truncar `body`; resumo no corpo; usuário pode colar o diagnóstico manualmente |
| `labels=` na query retorna 404 para usuários sem permissão | labels via `labels:` no YAML do issue form (`template=`), nunca na query string |
| `canLaunchUrl` falso negativo | tentar `launchUrl` e tratar exceção; fallback mailto; depois fila |
| Perda de relato offline | fila SQLite persistente; flush em 3 gatilhos; dead-letter nunca apaga sem ação do usuário |
| Vazamento de PII no diagnóstico | toggle opt-in padrão OFF; payload mínimo (versão/SO/modelo/logs W/E); logs sem PII; texto na UI avisa que a issue é pública |
| LGPD: falta de base/transparência | política de privacidade publicada; consentimento explícito por envio; e-mail do controlador; Data safety da Play Store correto |
| Regressão do que foi removido em `83885bce4` (proxy/PAT) | nenhuma credencial no app; entrega sempre via URL pré-preenchida aberta pelo próprio usuário |
