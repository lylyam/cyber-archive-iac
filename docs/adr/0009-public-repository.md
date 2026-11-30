# 0009 — A repository safe to publish

- **Status:** Accepted · **Date:** 2026-11-23

## Context
This repo is public, as a portfolio piece. Reading it must not help anyone use the
projects, and it must not expose personal data.

## Decision
- Never in the files: credentials or keys of any kind, secret values, Terraform
  state, plans, `backend.hcl`, email addresses or the billing account.
- No service account keys exist at all: Cloud Build uses its managed identity and
  the operator uses their own login.
- Secrets are containers only: values are added by hand and Terraform never reads
  them.
- CI has no cloud credentials (ADR-0007).
- `gitleaks` runs over the history before the repo is made public; GitHub secret
  scanning with push protection stays on.

## What stays visible, on purpose
Project IDs and numbers, bucket, service and service account names. None of them
grants access: every resource refuses any identity without a role on it.

The commit author email stays in the git history: it is the author's own choice
and grants no access to anything.

`gitleaks` 8.30.1 was run over the full history on 2026-11-30: no leaks found.

## Consequences
- If a secret ever leaks it is revoked and rotated at once; deleting the commit is
  not enough.
