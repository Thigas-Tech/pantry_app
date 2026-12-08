# Plano de Implementação — Feedback In-App (Pantry App)

**Autor do plano:** agente de pesquisa | **Data:** 2026-08 | **Repositório:** `/home/thiago/Projects/pantry_app` (Flutter, somente Android, `github.com/Thigas-Tech/pantry_app`)
**Escopo:** este documento é SOMENTE um plano. Nenhuma alteração no repositório foi feita.

---

## 1. Contexto e restrições do projeto

- **Offline-first**: o app funciona sem internet (sqflite local, cache de produtos, `internet_connection_checker` em `lib/providers/connectivity_provider.dart`).
- **Sem segredos no app**: commit `f5d33e46a` removeu credenciais embarcadas; o proxy serverless (Cloud Function segurando PAT do GitHub) foi removido em `1b9af2fff` porque exigia o plano pago Blaze do Firebase. Hoje o repo depende apenas do Firebase Spark (gratuito) — **não há backend disponível e não podemos recriar um sem violar a restrição de plano/custo**.
- **Histórico recuperado** (`git show 83885bce4^`): a implementação antiga tinha `lib/screens/feedback_screen.dart` (enum `IssueType`: bug/feature/feedback/regression/translation), `lib/services/github_issue_service.dart` (POST direto à API do GitHub com token em dev / proxy em release), `lib/database/feedback_queue_dao.dart` (tabela `feedback_queue`, migrations até v11 na época), `lib/services/device_id.dart` e ~34 chaves ARB de feedback. Tudo foi removido em `83885bce4` (#408).
- **LGPD (Lei 13.709/2018)**: consentimento deve ser livre, informado e inequívoco (art. 8º); o titular pode revogar (art. 18, VI); dados sensíveis nunca devem ser enviados sem base legal explícita. Logs podem conter nomes de produtos e timestamps — tratar como dados pessoais.
- **Regras do AGENTS.md**: strings visíveis só em `lib/l10n/app_en.arb` + `app_pt.arb` (depois `flutter gen-l10n`); testes com mocktail/sqflite_common_ffi em `test/unit` e `test/widget`; sem emoji; snackbar via `SnackbarHelper`; nunca logar segredos ou PII; análise estrita (`very_good_analysis` + strict modes) — `dart analyze --fatal-infos` deve passar; doc comments em tudo (o projeto roda `dart doc`).
- **Dependências atuais relevantes** (`pubspec.yaml`): `http`, `shared_preferences`, `sqflite`, `internet_connection_checker`, `flutter_riverpod`. **Não há** `url_launcher`, `package_info_plus` nem `device_info_plus` — será preciso adicioná-los.

---

## 2. Opções de transporte — avaliação

| Opção | Prós | Contras | Veredito |
|---|---|---|---|
| **A. GitHub Issues API com token no app** | Automático, cria issue de verdade | Token PAT expuesto pode ser extraído do APK → ✔ viola "sem segredos no app"; requer backend para esconder o token (Blaze) | **Descartada** (foi exatamente o que #407/#408/#409 eliminaram) |
| **B. POST HTTP para endpoint próprio do dev** | Total controle, fila server-side, rate limit | Requer servidor pago/always-on (contradiz Spark/offline-first e custo zero) | **Descartada como primária**; fica como opção futura se um backend gratuito existir (ex.: Cloudflare Worker no plano free) |
| **C. `mailto:` via `url_launcher`** | Sem segredos, chega no e-mail do dev, funciona offline-depois (rascunho no cliente de e-mail) | UX inferior (sai do app), sem fila automática, usuário pode não enviar | **Fallback** |
| **D. URL pré-preenchida de nova issue do GitHub via `url_launcher`** (`https://github.com/Thigas-Tech/pantry_app/issues/new?title=...&body=...&labels=bug,from-app`) | Sem nenhum segredo no app; o próprio usuário cria a issue autenticado no GitHub (funciona mesmo com repo público); respeita offline (fila local + reabertura quando online); labels automáticas (`from-app`, `bug`/`enhancement`); triagem nativa do GitHub | UX troca de app (abre navegador), não cria issue sem ação do usuário | **RECOMENDADA (primária)** |

**Recomendação final: D como transporte primário + C como fallback** quando o navegador/GitHub não puder abrir (ex.: `canLaunchUrl` falso) ou o usuário preferir e-mail. Isso cobre 100% dos casos sem segredos, sem backend e sem custo — alinhado ao plano Spark e ao offline-first.

### 2.1 Detalhes do transporte D

- Montar a URI com `Uri.encodeComponent` em `title`, `body` e `labels`:
  `https://github.com/Thigas-Tech/pantry_app/issues/new?title=<t>&body=<b>&labels=bug,from-app`
- Labels por tipo: `bug` → `bug,from-app`; `feature` → `enhancement,from-app`; `other` → `from-app`.
- Abrir com `url_launcher.launchUrl(uri, mode: LaunchMode.externalApplication)` após `canLaunchUrl`.
- O corpo pré-preenchido inclui a seção de diagnósticos **somente se o toggle estiver ligado** (ver §4).

### 2.2 Fallback C (mailto)

- `mailto:pantry-feedback@thigas.tech?subject=<t>&body=<b>` (endereço a confirmar com o thiago) via `url_launcher`, sempre com `canLaunchUrl` + snackbar de erro via `SnackbarHelper.showError` se não houver cliente de e-mail.

---

## 3. Fila offline (offline-first)

Reaproveitar o desenho recuperado de `feedback_queue_dao.dart`, adaptado ao esquema atual (versão do banco = **3** → nova migração para **versão 4**):

- **Tabela `feedback_queue`** (nova migração `v4_feedback_queue` em `lib/database/` Following o padrão de `_applyMigrations` em `database_helper.dart`):
  ```sql
  CREATE TABLE IF NOT EXISTS feedback_queue (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    type TEXT NOT NULL,            -- bug | feature | other
    title TEXT NOT NULL,
    description TEXT NOT NULL,
    include_diagnostics INTEGER NOT NULL DEFAULT 0,
    created_at INTEGER NOT NULL,
    sent INTEGER NOT NULL DEFAULT 0
  );
  ```
- **Fluxo**: ao enviar, se `connectivityProvider` indicar offline (ou `launchUrl` falhar por rede), gravar na fila e mostrar snackbar "salvo; será reaberto quando você estiver online" (`SnackbarHelper.showWithAction` com ação "Tentar agora" quando online).
- **Flush**: provider Riverpod (`feedbackQueueProvider`) que observa `connectivityProvider`; ao ficar online, lista pendentes (`sent = 0`) e abre a URL pré-preenchida correspondente (um por vez, com confirmação visual), marcando `sent = 1` após sucesso. Manter também um botão "Reenviar pendentes" na tela de feedback.
- **Limpeza**: apagar linhas `sent = 1` com mais de 30 dias (recuperado de `deleteStaleFailures`).
- **Persistência dos diagnósticos**: como logs e dados de dispositivo Mudam entre execuções, o diagnóstico é **renderizado no momento do envio** e embutido no `body` da issue — a fila guarda o texto final, não ponteiros.

---

## 4. Tela de feedback — campos do formulário

Nova tela `lib/screens/feedback_screen.dart` (`ConsumerStatefulWidget`, padrão do projeto):

1. **Tipo** (`enum FeedbackType { bug, feature, other }`) — dropdown ou `SegmentedButton`; mapeia para labels GitHub (`bug`, `enhancement`, só `from-app`).
2. **Título** — `TextFormField`, obrigatório, mín. 5 / máx. 120 caracteres (validação local espelhando a validação antiga do proxy: máx. 256 no servidor; usar 120 para UX).
3. **Descrição** — `TextFormField` multilinha, obrigatório, mín. 10 / máx. 4000 caracteres.
4. **Toggle "Incluir diagnósticos"** — **padrão DESLIGADO**, consentement explícito e granular (LGPD art. 8º). Ao ligar, mostrar texto explicando exatamente o que será enviado:
   - versão do app (`package_info_plus`: `appName`, `version`, `buildNumber`);
   - sistema operacional e versão (`device_info_plus`: Android SDK int, `version.release`);
   - modelo do dispositivo (`device_info_plus`: `model`, `manufacturer`) — nunca IMEI/serial/identifiers;
   - logs recentes da sessão (apenas warnings/erros do `logMessage` — ver §5).
5. **Botão enviar** — desabilitado enquanto envia (`_isSubmitting`); sucesso → snackbar via `SnackbarHelper` + opção de abrir a issue criada; falha de rede → gravar na fila (§3).

**Corpo pré-preenchido da issue** (template markdown, sem emoji):

```
## <Título>

<Tipo em inglês: Bug report / Feature request / Other>

<Descrição>

---
### Diagnostics (only if the user opted in)
- App: Pantry App 1.0.0 (100)
- OS: Android 15 (SDK 35)
- Device: <manufacturer> <model>
- Logs:
```
<últimas N linhas de warning/error>
```
```

---

## 5. Diagnósticos e privacidade (LGPD)

- **Coleta mínima**: SOMENTE com o toggle ligado e somente os 4 itens acima. Nada de inventário, nomes de produtos do usuário, localização, contatos ou identificadores de dispositivo persistentes.
- **Logs**: o `lib/utils/logger.dart` atual escribe direto no `developer.log` sem buffer. Adicionar um **ring buffer em memória** (ex.: últimas 100 entradas de warning/error com timestamp) que o feedback lê; nunca persistir logs em disco. O aviso na UI deve dizer que logs podem conter nomes de produtos e horários (chave `logsPrivacyNote` recuperada do ARB antigo).
- **Sem PII no log**: manter a regra do AGENTS.md "nunca logar segredos ou PII"; o buffer herda essa política.
- **Base legal / transparência (LGPD)**:
  - texto de consentimento claro na própria tela (finalidade: diagnosticar o problema reportado; controlador: thiago/Thigas-Tech; sem transferência internacional além do GitHub, informar isso);
  - o envio é **opt-in por envio** (toggle por formulário), não um consentement global permanente;
  - mencionar na Política de Privacidade do app (Play Store) que relatórios de bug podem conter dados de dispositivo quando o usuário opta por incluir diagnósticos;
  - o usuário pode editar o texto pré-preenchido no GitHub antes de criar a issue — controle final nas mãos dele (art. 18).
- **Retenção**: fila local só guarda o texto do próprio usuário; linhas enviadas expiram em 30 dias; nada é enviado a servidores além do GitHub (público) chosen pelo usuário.

---

## 6. Ponto de entrada — Settings

Em `lib/screens/settings_screen.dart`, após o divisor (`const Divider()`), adicionar:

```dart
ListTile(
  leading: const Icon(Icons.feedback_outlined),
  title: Text(l10n.sendFeedback),
  subtitle: Text(l10n.sendFeedbackSubtitle),
  trailing: const Icon(Icons.chevron_right),
  onTap: () => Navigator.of(context).push(
    MaterialPageRoute<void>(builder: (_) => const FeedbackScreen()),
  ),
),
```

E, se houver pendentes na fila, um segundo tile "Feedback pendente: {count}" (chave recuperada `pendingFeedback`) que abre a tela já na seção de pendentes. Navegação segue o padrão `MaterialPageRoute` já usado em `ManageInventoriesScreen`.

---

## 7. L10n — chaves ARB (en + pt)

Adicionar a `lib/l10n/app_en.arb` e `lib/l10n/app_pt.arb` (depois `flutter gen-l10n`; `untranslated.json` faz o CI falhar se faltar tradução — há `test/unit/l10n_coverage_test.dart`):

| Chave | en | pt |
|---|---|---|
| `sendFeedback` | Send feedback | Enviar feedback |
| `sendFeedbackSubtitle` | Report a bug or suggest an idea | Reportar um bug ou sugerir uma ideia |
| `feedbackType` | Type | Tipo |
| `bugReport` | Bug report | Reportar bug |
| `featureRequest` | Feature request | Sugerir recurso |
| `generalFeedback` | Other | Outro |
| `feedbackTitle` | Title | Título |
| `feedbackTitleRequired` | Title is required (min 5 characters) | Informe um título (mín. 5 caracteres) |
| `feedbackDescription` | Description | Descrição |
| `feedbackDescriptionRequired` | Description is required (min 10 characters) | Descreva o problema (mín. 10 caracteres) |
| `includeDiagnostics` | Include diagnostics | Incluir diagnósticos |
| `includeDiagnosticsExplanation` | App version, OS, device model and recent error logs. You can review everything before submitting. | Versão do app, sistema operacional, modelo do dispositivo e erros recentes. Você revisa tudo antes de enviar. |
| `logsPrivacyNote` | Logs may contain product names and timestamps. | Os logs podem conter nomes de produtos e horários. |
| `submitFeedback` | Submit | Enviar |
| `feedbackQueuedOffline` | You are offline. Your report was saved and will be ready to send when you are back online. | Você está offline. O relato foi salvo e ficará pronto para enviar quando voltar online. |
| `feedbackOpenedInBrowser` | Review and submit your report on GitHub. | Revise e envie seu relato no GitHub. |
| `feedbackSubmissionFailed` | Could not open the report. It was saved locally — try again. | Não foi possível abrir o relato. Ele foi salvo localmente — tente de novo. |
| `feedbackPending` | Pending reports: {count} | Relatos pendentes: {count} |
| `feedbackResendPending` | Resend pending | Reenviar pendentes |
| `feedbackPrivacyTitle` | What we send | O que enviamos |
| `feedbackPrivacyBody` | Only what you typed, plus diagnostics if you enable the toggle. Nothing is sent without your action on GitHub. | Apenas o que você digitou, mais diagnósticos se você ativar a opção. Nada é enviado sem a sua ação no GitHub. |

---

## 8. Estrutura de arquivos proposta

```
lib/screens/feedback_screen.dart            — formulário (ConsumerStatefulWidget)
lib/models/feedback_report.dart             — enum FeedbackType + modelo imutável do relato
lib/services/feedback_service.dart          — monta a issue URL/mailto, decide fila vs. envio, flush
lib/services/diagnostics_service.dart       — coleta versão/OS/device + ring buffer de logs
lib/database/feedback_queue_dao.dart        — DAO da tabela feedback_queue (recuperado/adaptado)
lib/database/database_helper.dart           — _databaseVersion 3 → 4 + migration v4
lib/providers/feedback_provider.dart        — providers Riverpod (fila, flush no connectivityProvider)
lib/utils/log_buffer.dart                   — ring buffer em memória dos logs (warnings/erros)
lib/screens/settings_screen.dart            — novo ListTile de entrada
lib/l10n/app_en.arb / app_pt.arb            — chaves da §7
pubspec.yaml                                — + url_launcher, package_info_plus, device_info_plus
android/app/src/main/AndroidManifest.xml    — queries: https (launchUrl) e mailto (<intent> / <queries>)
test/unit/feedback_service_test.dart        — mocktail: montagem da URL, fila offline, flush
test/unit/feedback_queue_dao_test.dart      — sqflite_common_ffi
test/unit/diagnostics_service_test.dart     — payload de diagnóstico sem PII
test/widget/feedback_screen_test.dart       — formulário, validação, toggles
test/widget/settings_screen_test.dart       — entrada "Enviar feedback" presente
```

**Doc comments**: todas as classes/funções/membros públicos com `///` (padrão do projeto; `dart doc` passa no CI). Sem emoji em código, docs, commits e ARB.

---

## 9. Testes

- **Unitários** (`test/unit`, mocktail + sqflite_common_ffi):
  - `feedback_service`: URL gerada contém `title`/`body`/`labels` corretos e URL-encoded; tipo→label mapeado certo; offline → grava na fila e não abre URL; online → `launchUrl` chamado e fila não cresce; fallback mailto quando `canLaunchUrl` falso.
  - `feedback_queue_dao`: insert/getPending/markSent/deleteStale (30 dias).
  - `diagnostics_service`: payload contém versão/OS/modelo e **não** contém IMEI/serial; buffer de logs limitado a N entradas e só warnings/erros.
- **Widget** (`test/widget`): formulário valida campos vazios; toggle de diagnósticos padrão off; snackbar de "offline/queued"; tile novo visível em Settings.
- **Cobertura l10n**: `l10n_coverage_test.dart` já garante paridade en/pt automaticamente.
- **Gates**: `dart format`, `dart analyze --fatal-infos --fatal-warnings`, `custom_lint`, `flutter test` (pre-push) — todos obrigatórios segundo AGENTS.md.

---

## 10. Checklist de entrega ( quando implementar )

1. Branch `feat/in-app-feedback` a partir de `main`.
2. Dependências + AndroidManifest queries.
3. Migração v4 + DAO + providers + serviço + diagnostics + log buffer.
4. Tela + entrada em Settings.
5. ARB en/pt + `flutter gen-l10n`.
6. Testes unitários/widget + l10n.
7. Gates do AGENTS.md passando; PR com CI verde; squash-merge.
8. Atualizar CHANGELOG.md e README/AGENTS.md se necessário (regra 7 do AGENTS.md).
