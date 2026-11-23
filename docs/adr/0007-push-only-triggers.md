# 0007 — Cloud Build triggers only on push, never on pull requests

- **Status:** Accepted · **Date:** 2026-11-23

## Context
The app repo is public. A pull request trigger runs the contributor's build file
with the trigger's service account: anyone could fork, change `cloudbuild.yaml`
and run code with the project's permissions and on its bill.

## Decision
Only push triggers: `^main$` builds and deploys prod, `^dev$` builds and deploys
the dev service. Only people with write access can push to those branches, and
both are protected on GitHub.

## Consequences
- Pull requests from forks run nothing in Google Cloud. Checks on pull requests
  live in GitHub Actions without cloud credentials.
