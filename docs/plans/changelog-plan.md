# Plano de implementação — Changelog "What's New" no Pantry App

> Documento de planejamento apenas. Nenhuma alteração foi feita no repositório.
> Estado atual do repo: `main` em `1.0.0+100`, sem nenhuma implementação de changelog no código atual (a implementação antiga foi removida no "clean restart" — ver histórico git abaixo).

## 1. Objetivo

Exibir automaticamente, na **primeira inicialização após uma atualização do app** (versão nova instalada), um diálogo/folha com as novidades da versão, listando mudanças por versão, com comportamento "não mostrar novamente para esta versão". Strings localizadas em inglês e português, testes unitários + de widget, e integração com o processo de release (CHANGELOG.md + releases do GitHub).

## 2. Contexto do repositório (pesquisa feita)

- **Stack**: Flutter (Dart SDK `^3.11.5`), Riverpod 3.x (`NotifierProvider`), `shared_preferences` já é dependência e já existe `sharedPreferencesProvider` + `SettingsKeys` em `lib/providers/settings_provider.dart` — ponto natural para pendurar as novas chaves.
- **Versão do app**: `pubspec.yaml` `version: 1.0.0+100`. **Não há `package_info_plus` hoje** — será necessário adicionar a dependência para ler `version` + `buildNumber` em runtime.
- **Startup**: `lib/main.dart` roda init (notificações, prune de cache) dentro de um `ProviderContainer` antes do `runApp`. `lib/app.dart` define `MaterialApp` com l10n (`AppLocalizations`, `supportedLocales` en/pt, fallback para en) e `home: PantryShell`.
- **Shell**: `lib/screens/pantry_shell.dart` é um `ConsumerStatefulWidget` com `IndexedStack` + `NavigationBar` (Pantry/Scan/Compras/Ajustes). É o lugar ideal para disparar a exibição após o primeiro frame (`WidgetsBinding.instance.addPostFrameCallback`).
- **l10n**: ARB em `lib/l10n/app_en.arb` (template) e `app_pt.arb`; `l10n.yaml` gera `app_localizations.dart` com `nullable-getter: false` e relatório `untranslated.json` — **o CI falha se houver chave não traduzida** (`ci.yml` job `static`). Regra do AGENTS.md nº 1: toda string visível vai nos ARB + `flutter gen-l10n`. Existe `test/unit/l10n_coverage_test.dart`.
- **Qualidade (gates obrigatórios)**: `dart format` (80 col), `dart analyze --fatal-infos --fatal-warnings` (very_good_analysis + strict), `dart run custom_lint` (riverpod_lint), testes em `test/unit` e `test/widget` com `flutter test --concurrency=2` (mocks com mocktail). Regras: sem emoji, sem PII em logs, strings via l10n.
- **Release/CI**: `.github/workflows/deploy-playstore.yml` dispara **apenas em `release: published`** com tag `vX.Y.Z` ou `vX.Y.Z+N` e deriva a versão do pubspec da tag (`sed` no `version:`). Ou seja, **cada release do GitHub = uma nova versão do app** — o gatilho perfeito para o changelog. `ci.yml` roda static/unit/widget/build em PRs.
- **Histórico git (lições aprendidas)** — já houve implementação anterior, removida no restart:
  - `815dbfefb` "feat: changelog-at-startup bottom sheet": parser de markdown (`ChangelogParser`), `WhatsNewSheet` (bottom sheet rolável), flag `changelog_show_pending` gravada no `main.dart` ao detectar mudança de versão, sheet exibido no `PantryShell` via post-frame, 3 chaves ARB, CHANGELOG.md como asset, 21 testes de parser + 7 de widget.
  - `19e78f3ae`: filtro de seções dev-only e `filterUnseen()` com chave `changelog_last_seen_version` — mostrar só o que o usuário ainda não viu.
  - `11fb94e8d`: substituiu o parse do CHANGELOG.md por um `USER_CHANGELOG.md` escrito à mão (menos frágil que parsear markdown dev).
  - `4c11eefb3`: lição de bug real — `rootBundle.loadString` lança `FlutterError` (Error, não Exception); o catch precisa ser `catch (Object)` e mostrar snackbar com chave ARB dedicada (`changelogLoadFailed`).

## 3. Onde vive o conteúdo do changelog (decisão)

**Recomendação: asset local bilíngue, versionado no próprio app.**

- O app é **offline-first** (despensa, cache SQLite, modo offline explícito) — buscar da API de releases do GitHub quebraria o primeiro lançamento após update sem internet e adicionaria latência/falha de rede na primeira tela. Melhor prática para app offline-first: embutir o conteúdo.
- Estrutura recomendada (JSON por idioma, parseável e sem ambiguidade de markdown):
  ```
  assets/changelog/whats_new_en.json
  assets/changelog/whats_new_pt.json
  ```
  ```json
  {
    "entries": [
      {
        "version": "1.1.0",
        "build": "101",
        "date": "2026-08-20",
        "sections": {
          "added": ["..."],
          "changed": ["..."],
          "fixed": ["..."]
        }
      }
    ]
  }
  ```
- **CHANGELOG.md continua sendo a fonte da verdade para devs** (Keep a Changelog). O conteúdo exibido ao usuário é derivado dele: ou (a) um arquivo `USER_CHANGELOG` escrito à mão por release (abordagem do commit antigo — simples e robusto), ou (b) parse do CHANGELOG.md com filtro de seções dev-only. Para suportar **en + pt**, a recomendação final é o par de JSONs acima, mantidos manualmente a partir do CHANGELOG.md em cada release (ver §8).
- Alternativa descartada: buscar o `body` da release atual via GitHub Releases API (`http` já é dependência) — útil como *fallback* opcional no futuro, mas não como fonte primária.
- Registrar os assets no `pubspec.yaml`:
  ```yaml
  flutter:
    assets:
      - assets/changelog/whats_new_en.json
      - assets/changelog/whats_new_pt.json
  ```

## 4. Detecção de versão e schema de armazenamento

- Adicionar `package_info_plus: ^8.x` em `dependencies` (padrão da comunidade para ler `PackageInfo.version` e `PackageInfo.buildNumber`; `version` = `1.1.0`, `buildNumber` = `101`). Versão canônica: `'${info.version}+${info.buildNumber}'`, que corresponde ao formato `version: X.Y.Z+N` do pubspec e às tags `vX.Y.Z+N`.
- **Chaves no SharedPreferences** (adicionar em `SettingsKeys`, `lib/providers/settings_provider.dart`):
  - `changelog_last_seen_version` (string, ex.: `"1.1.0+101"`) — versão para a qual o usuário já viu o changelog. **Ausente = primeira instalação** → mostrar (a menos que o usuário tenha desativado — ver abaixo).
  - `changelog_show_pending` (string `'true'/'false'`) — flag escrita no `main()` antes do `runApp` quando a versão instalada difere da última vista; o `PantryShell` lê essa flag no `initState` e exibe após o primeiro frame. Desacopla a escrita (async, pré-runApp) da exibição (precisa de `context`).
  - Opcional: `changelog_enabled` (bool, padrão `true`) — toggle em Ajustes para desativar totalmente ("não mostrar changelogs"). O "não mostrar novamente **para esta versão**" é o comportamento padrão ao dispensar o diálogo (grava `changelog_last_seen_version` = versão atual); o toggle global é extra de UX.
- **Fluxo**:
  1. `main()`: `PackageInfo.fromPlatform()` → `current = version+buildNumber`; ler `changelog_last_seen_version`; se `current != lastSeen` → `prefs.setString('changelog_show_pending', 'true')` (com await, como na lição do commit `19e78f3ae`).
  2. `PantryShell.initState` → `_showWhatsNewIfPending()`: se flag pendente e `changelog_enabled` → carregar asset do idioma atual (`AppLocalizations.of(context).localeName` → `en`/`pt`, fallback `en`), parsear JSON, filtrar entradas com versão > `lastSeen` e <= `current` (comparação semver/build numérico), exibir.
  3. Ao dispensar (botão ou toque fora, se permitido): `changelog_show_pending=false` e `changelog_last_seen_version=current`. **Só grava "visto" ao dispensar**, garantindo "não mostrar de novo nesta versão" mas permitindo reabrir manualmente em Ajustes.
  4. Falha ao carregar/parsear asset: `catch (Object)` (lição do commit `4c11eefb3` — `rootBundle` lança `FlutterError`), logar com `logError` e mostrar snackbar via `SnackbarHelper` com a chave ARB `changelogLoadFailed`; limpar a flag pendente para não travar.

## 5. UI: dialog vs bottom sheet

**Recomendação: modal bottom sheet (Material 3)**, como na implementação histórica (`WhatsNewSheet`):

- Conteúdo potencialmente longo e rolável (várias versões desde o último acesso) — bottom sheet com `showModalBottomSheet(isScrollControlled: true)` dá área útil maior que um `AlertDialog` e preserva o contexto do app.
- Se o conteúdo for sempre curto (só a versão atual), um `AlertDialog` simples também serve; o sheet cobre os dois casos.
- Estrutura: título "What's new" + `versionName (buildNumber)` por entrada, seções com rótulos (`Added`/`Changed`/`Fixed` traduzidos via ARB), lista com bullets, botão "OK/Entendi" (`whatsNewDismiss`). Sem emoji (regra do AGENTS.md nº 4). Respeitar tema claro/escuro (testar ambos).
- Exibição: `WidgetsBinding.instance.addPostFrameCallback` no `PantryShell` (não bloqueia a primeira pintura).
- **Entrada manual**: `ListTile` em `lib/screens/settings_screen.dart` ("What's new" / "Novidades") que abre o mesmo sheet com **todas** as entradas (sem filtro de "não vistas"), sem gravar `lastSeen`.

## 6. Arquivos novos/alterados (proposta)

| Arquivo | Alteração |
|---|---|
| `pubspec.yaml` | adicionar `package_info_plus`; registrar assets do changelog |
| `assets/changelog/whats_new_en.json`, `whats_new_pt.json` | novo — conteúdo por versão e idioma |
| `lib/models/changelog_entry.dart` | novo — modelo (`version`, `build`, `date`, `sections`) + `fromJson` |
| `lib/services/changelog_service.dart` | novo — carrega asset do locale, parseia JSON, `filterUnseen(entries, lastSeen, current)`, comparação de versão |
| `lib/providers/changelog_provider.dart` | novo — providers Riverpod: versão atual (`PackageInfo`), flag pendente, last-seen; segue o padrão dos notifiers de `settings_provider.dart` |
| `lib/providers/settings_provider.dart` | adicionar chaves `SettingsKeys.changelogLastSeenVersion`, `changelogShowPending`, `changelogEnabled` |
| `lib/widgets/whats_new_sheet.dart` | novo — `showWhatsNewSheet(context, entries)` |
| `lib/main.dart` | `_handleAppUpdate()`: detectar mudança de versão e gravar flag pendente |
| `lib/screens/pantry_shell.dart` | `initState` → checar flag → pós-frame → exibir sheet → gravar last-seen ao dispensar |
| `lib/screens/settings_screen.dart` | `ListTile` "Novidades" para abrir o sheet manualmente |
| `lib/l10n/app_en.arb`, `app_pt.arb` | novas chaves (abaixo) + `flutter gen-l10n` |
| `test/unit/changelog_service_test.dart` | parse, filtro unseen, comparação de versão, fallback de locale |
| `test/widget/whats_new_sheet_test.dart` | renderização, dispensar grava versão, múltiplas versões, tema escuro |
| `test/widget/pantry_shell_changelog_test.dart` | exibe após update, não exibe na mesma versão, erro de asset → snackbar |
| `CHANGELOG.md` | registrar a feature na entrada da próxima versão |

## 7. Chaves l10n (ARB en + pt)

- `whatsNewTitle` — "What's new" / "Novidades"
- `whatsNewDismiss` — "Got it" / "Entendi"
- `whatsNewVersionLabel` — "Version {version} ({build})" / "Versão {version} ({build})" (placeholder)
- `whatsNewSectionAdded` / `whatsNewSectionChanged` / `whatsNewSectionFixed` — "Added"/"Changed"/"Fixed" e pt
- `changelogLoadFailed` — "Couldn't load the changelog" / "Não foi possível carregar as novidades"
- `settingsWhatsNew` — "What's new" / "Novidades" (ListTile em Ajustes)
- `changelogEnabled` / `changelogEnabledSubtitle` — toggle opcional em Ajustes
- Lembrar: rodar `flutter gen-l10n`; o CI falha se `untranslated.json` não for `{}`.

## 8. Integração com o processo de release (CHANGELOG.md + GitHub)

1. **Durante o desenvolvimento**: entradas vão para o `CHANGELOG.md` (seção da próxima versão, Keep a Changelog: Added/Changed/Fixed).
2. **No release**: ao preparar a tag `vX.Y.Z(+N)`:
   - adicionar a entrada correspondente em `assets/changelog/whats_new_en.json` e `whats_new_pt.json` (copiar do CHANGELOG.md, traduzir para pt, remover seções dev-only — lição do commit `19e78f3ae`);
   - criar a GitHub Release com a mesma tag; o `body` da release pode espelhar o CHANGELOG.md (fonte para store listing / fallback futuro via API).
3. **CI**: o `deploy-playstore.yml` já deriva a versão da tag — nenhuma mudança obrigatória, mas sugerem-se duas checagens baratas:
   - passo opcional no job `static` do `ci.yml` (script Dart/shell simples) que valida que todo JSON do changelog é JSON válido e que existe entrada para a versão sendo releaseada — idealmente no próprio `deploy-playstore.yml` antes do build, comparando a tag com as entradas do asset;
   - garantir que `flutter gen-l10n` + `untranslated.json == {}` já cobrem as novas chaves ARB.
4. Como cada release publicada gera um novo `versionCode`, o app instalado sempre sabe que houve update comparando `version+buildNumber` com `changelog_last_seen_version` — tag → versão → flag pendente → sheet fecha o ciclo.

## 9. Testes

- **Unit (`test/unit/changelog_service_test.dart`)**: parse do JSON (válido, malformado → erro tipado), `filterUnseen` (versões maiores que lastSeen e ≤ current; semver com build; lista vazia), seleção de asset por locale (pt → `whats_new_pt.json`, locale desconhecido → fallback en), `SharedPreferences.setMockInitialValues` para o fluxo de flags; mocks com **mocktail** (padrão do projeto).
- **Widget (`test/widget/whats_new_sheet_test.dart`)**: renderiza título/versões/seções em en e pt; dispensar chama callback de "visto"; múltiplas versões; tema escuro; **erro de asset** (simular via canal `flutter/assets` como no commit `4c11eefb3`) → snackbar `changelogLoadFailed`.
- **Widget (`test/widget/pantry_shell_changelog_test.dart`)**: com flag pendente → sheet aparece após o primeiro frame; sem flag → não aparece; dispensar grava `changelog_last_seen_version` e não reexibe no próximo launch (simulado); toggle desativado → não exibe.
- **l10n**: `test/unit/l10n_coverage_test.dart` já valida cobertura; as novas chaves entram em ambos os ARB.
- Rodar os gates localmente antes do push: `dart format`, `dart analyze --fatal-infos --fatal-warnings`, `dart run custom_lint`, `flutter test --concurrency=2 test/` (hooks de pre-commit/pre-push já fazem isso).

## 10. Riscos e mitigação

- **Parse de markdown é frágil** → usar JSON estruturado (ou USER_CHANGELOG.md escrito à mão) em vez de parsear CHANGELOG.md em runtime.
- **`rootBundle.loadString` lança `Error`, não `Exception`** → `catch (Object)` + snackbar dedicado + limpar flag.
- **Changelog no idioma errado** → selecionar asset pelo `localeName` do `AppLocalizations` com fallback en; cobrir com teste.
- **Primeira instalação mostra o changelog inteiro** → comportamento aceitável (todas as entradas ≤ versão atual) ou restringir às últimas N entradas; decisão de produto a registrar.
- **Emoji no conteúdo** → proibido pelas regras do repo; validar no passo de CI do release.
- **Atraso na primeira tela** → não bloquear `runApp`; exibir via post-frame callback.
