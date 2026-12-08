# lib/utils/ — small stateless helpers

Pure helpers with no state: `date_helpers.dart`, `logger.dart` (structured redacted logging + in-memory ring buffer/breadcrumbs), `log_redactor.dart` (PII/secret redaction applied to every log line), `snackbar_helper.dart`.

## What belongs here

- Functions that depend only on their inputs.

## What does NOT belong here

- Anything that touches BuildContext, providers, database, or network — those belong in `lib/screens/`, `lib/providers/`, `lib/database/`, `lib/services/` respectively.
