# Proof-read do plano de l10n (l10n-validator, 2026-12-08)

Parecer: APROVAR COM AJUSTES.

## Erros corrigidos
1. required-resource-attributes NAO e sobre traducoes faltantes — e sobre metadados @chave (description/placeholders); quebra build ate completar metadados, nao traducoes. Tradocoes faltantes sao warning + untranslated-messages-file (nao falha sozinha no CI — precisa checar arquivo vazio).
2. Multiplos templates ARB com output-class distintos NAO e suportado numa unica config l10n.yaml.
3. synthetic-package: deprecated desde ~3.22, removido em versoes recentes; no projeto ja nao e usado.

## Confirmado
- Opcoes l10n.yaml existem (nullable-getter, required-resource-attributes, untranslated-messages-file, preferred-supported-locales).
- ICU plural/select OK (cuidado com apostrofo = quoting, escapar '').
- flutter gen-l10n falha (exit != 0) em ARB malformado.
- openfoodfacts-dart v3.32.0: OpenFoodAPIClient, User, saveProduct, SendImage/addProductImage, campos localizados — conferido.
- smooth-app usa Crowdin (translate.openfoodfacts.org).

## Riscos omitidos
- nullable-getter: true muda getters para String? e quebra codigo existente (89 chaves) — manter false ou orcar migracao.
- required-resource-attributes quebra build ate metadados completos.
- Fallback de locale precisa localeResolutionCallback/supportedLocales no MaterialApp.
- RTL (ar/he) precisa golden tests.
- Codigo gerado ja esta commitado — decidir politica (manter ou gitignore + gen-l10n no CI).

## Plano revisado (Fases)
F1: l10n.yaml explicito (nullable-getter: false), localeResolutionCallback fallback en, manter codigo gerado commitado. F2: ICU plural/select, blocos @chave, untranslated-messages-file no CI. F3: CI gen-l10n + check untranslated + analyze + testes golden por locale + lint proibindo Text literal. F4: openfoodfacts-dart para escrita/foto e campos localizados.
