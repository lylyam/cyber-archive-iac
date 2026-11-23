# 0005 — State in the central bucket; each project is its own quota project

- **Status:** Accepted · **Date:** 2026-11-23

## Context
The governance (bootstrap) repo keeps every Terraform state in one central
bucket, one prefix per repo. Calls run with the operator's user credentials, which
need a quota project, and the called API must be enabled in it.

## Decision
- State under the prefix `cyber-archive` of the central bucket. The backend is
  partial: its values live in `backend.hcl`, which is not in git, and
  `backend.hcl.example` documents it.
- One provider per project, each with `billing_project` set to its own project
  and `user_project_override = true`. The bootstrap enables
  `serviceusage` and `cloudresourcemanager` in both, so each can enable the rest.

## Consequences
- The quota project only counts requests: it never moves cost between projects,
  and the web project stays without billing.
- Resources of the web project use `provider = google.web`.
