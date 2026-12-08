# Privacy Policy — Pantry App

# Política de Privacidade — App Despensa

**Last updated / Última atualização:** 2026-12-08

## English

Pantry App ("the app") is an offline-first pantry manager developed by Thiago
Assis Fernandes ("the controller"). This policy describes what data the app
collects, how it is used, and your rights under the Brazilian General Data
Protection Law (Lei 13.709/2018, "LGPD").

### What the app collects

- **Pantry data (products, quantities, expiry dates, prices, shopping lists,
  product photos):** stored **only on your device** in a local SQLite
  database. It is never transmitted by the app. The database is excluded
  from backups (`allowBackup="false"`).
- **Product lookups:** when you scan or search a barcode, the barcode and
  your chosen language are sent to the public Open Food Facts API
  (world.openfoodfacts.org). Product names you type manually are sent only
  when you explicitly search for them.
- **Product contributions:** if you submit a new product or photo to Open
  Food Facts, the credentials used are provided by you at build time and are
  sent only to Open Food Facts.
- **Diagnostics (optional, opt-in):** only when you explicitly enable
  "Include diagnostics" in the in-app feedback form, the app attaches an
  allowlist-only bundle to the feedback report: app version and build
  number, Android version, device brand/model, aggregate database counts
  (numbers only) and recent log lines (already redacted: no emails, CPF,
  tokens or other secrets/PII are ever logged).
- **Logs:** the app keeps a local, redacted log file on the device (rotated,
  max ~1.5 MB). It never leaves the device unless you attach it to a
  feedback report.

### What the app NEVER collects

IMEI, serial number, Android ID, advertising ID, MAC address, IP address,
precise location, contacts, photos outside the product-photo feature, or the
contents of your pantry. The app has no analytics, no advertising SDK and no
third-party crash reporting.

### Feedback reports

In-app feedback (bug reports, feature requests) is delivered as a **public
GitHub issue** in `Thigas-Tech/pantry_app`, opened by your own browser. You
review and can edit the pre-filled content (including removing diagnostics)
before submitting. GitHub acts as an independent third party under its own
terms. A `mailto:` fallback to the controller's contact email exists if no
browser is available. Reports that cannot be sent immediately are queued on
the device and deleted after successful delivery.

### Legal basis and your rights (LGPD)

Local processing is based on legitimate interest (art. 7, IX) with data
minimization (art. 6, III). Sending a feedback report and attaching
diagnostics require your explicit consent (art. 7, I), which you can revoke
at any time (art. 8, §5) by not submitting, or by deleting the issue.

Under arts. 17–22 you may request access, correction, deletion, portability
and information about sharing of your data. Contact the controller at
**pantry-feedback@thigas.tech** to exercise any right (for example, asking
us to delete a public issue you submitted).

### Advertising (Google Mobile Ads / UMP)

The free version shows banner ads served by Google AdMob. Before any ad is
loaded, the app asks for consent through Google's User Messaging Platform
(UMP); you can change your choice anytime in Settings → "Ad preferences".
The ads SDK may use the Android Advertising ID (the `AD_ID` permission is
declared for this and matches the "Advertising ID: yes" Play Console
declaration). Pantry Pro users see no ads. Ad-related data is handled by
Google under its own privacy policy and is never mixed with your pantry,
receipt or feedback data, which stay on-device.

### Data safety declaration (Google Play)

The app does not collect or share pantry, receipt or feedback data for
advertising or analytics purposes. Advertising is handled solely by the
Google Mobile Ads SDK after consent, using at most the Advertising ID.
Feedback content is user-initiated and sent to a public third party
(GitHub) under the user's control.

### Children

The app is not directed at children under 13 (art. 14). Feedback submitted
by minors can be removed on request.

## Português (Brasil)

O App Despensa ("o app") é um gerenciador de despensa offline-first desenvolvido
por Thiago Assis Fernandes ("o controlador"). Esta política descreve quais
dados o app coleta, como são usados e seus direitos segundo a Lei Geral de
Proteção de Dados (Lei 13.709/2018, "LGPD").

### O que o app coleta

- **Dados da despensa (produtos, quantidades, validades, preços, listas de
  compras, fotos de produtos):** armazenados **apenas no seu dispositivo** em
  um banco SQLite local. Nunca são transmitidos pelo app. O banco é excluído
  de backups (`allowBackup="false"`).
- **Consulta de produtos:** ao ler ou buscar um código de barras, o código e o
  idioma escolhido são enviados à API pública do Open Food Facts. Nomes digitados
  manualmente só são enviados quando você faz uma busca explícita.
- **Diagnósticos (opcional, com seu consentimento):** somente quando você ativa
  "Incluir diagnósticos" no formulário de feedback, um pacote limitado por
  allowlist é anexado: versão e build do app, versão do Android, marca/modelo
  do dispositivo, contagens agregadas do banco (somente números) e linhas
  recentes de log (já redactadas: e-mails, CPF, tokens e outros segredos/PII
  nunca são registrados).
- **Logs:** o app mantém um arquivo de log local e redactado no dispositivo
  (com rotação, máx. ~1,5 MB). Ele nunca sai do dispositivo, exceto se você o
  anexar a um relato de feedback.

### O que o app NUNCA coleta

IMEI, número de série, Android ID, identificador de publicidade, endereço MAC,
endereço IP, localização precisa, contatos, fotos fora do recurso de foto de
produto, ou o conteúdo da sua despensa. O app não tem analytics, SDK de
publicidade nem crash reporting de terceiros.

### Relatos de feedback

Feedback enviado pelo app (bugs, pedidos de recursos) é entregue como uma
**issue pública no GitHub** em `Thigas-Tech/pantry_app`, aberta pelo seu próprio
navegador. Você revisa e pode editar o conteúdo pré-preenchido (incluindo
remover os diagnósticos) antes de enviar. Relatos que não podem ser enviados
imediatamente ficam enfileirados no dispositivo e são apagados após a entrega.

### Base legal e seus direitos (LGPD)

O processamento local tem base no legítimo interesse (art. 7.º, IX), com
minimização de dados (art. 6.º, III). O envio de feedback e o anexo de
diagnósticos exigem seu consentimento explícito (art. 7.º, I), revocável a
qualquer momento (art. 8.º, §5.º). Nos arts. 17–22 você pode pedir acesso,
correção, exclusão, portabilidade e informações sobre compartilhamento.
Contate o controlador em **pantry-feedback@thigas.tech** para exercer qualquer
direito (por exemplo, pedir a exclusão de uma issue pública que você enviou).

### Publicidade (Google Mobile Ads / UMP)

A versão gratuita exibe anúncios em banner veiculados pelo Google AdMob.
Antes de qualquer anúncio carregar, o app pede consentimento pela User
Messaging Platform (UMP) do Google; você pode mudar sua escolha a qualquer
momento em Configurações → "Preferências de anúncios". O SDK de anúncios pode
usar o Advertising ID do Android (a permissão `AD_ID` é declarada para isso e
corresponde à declaração "Advertising ID: sim" no Play Console). Usuários do
Pantry Pro não veem anúncios. Dados de publicidade são tratados pelo Google
segundo a política de privacidade dele e nunca são misturados com dados da
despensa, de cupons ou de feedback, que permanecem no dispositivo.

### Declaração de segurança de dados (Google Play)

O app não coleta nem compartilha dados da despensa, de cupons ou de feedback
para fins de publicidade ou analytics. A publicidade é tratada somente pelo
SDK do Google Mobile Ads após consentimento, usando no máximo o Advertising
ID. O conteúdo do feedback é iniciado pelo usuário e enviado a um terceiro
público (GitHub) sob controle do usuário.

### Menores

O app não é direcionado a menores de 13 anos (art. 14). Feedback enviado por
menores pode ser removido a pedido.
