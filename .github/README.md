# .github/ — GitHub configuration

## What belongs here

- `workflows/` — CI/CD pipelines (see `.github/workflows/README.md`).
- `ISSUE_TEMPLATE/`, `PULL_REQUEST_TEMPLATE.md` when added.

## What does NOT belong here

- Secrets or keystores — deploy credentials live in GitHub repository secrets (`gh secret list`), never in files.
