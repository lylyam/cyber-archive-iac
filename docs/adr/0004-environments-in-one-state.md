# 0004 — Both environments in one state

- **Status:** Accepted · **Date:** 2026-11-23

## Context
Prod and dev share the build pipeline, the registry and the media bucket. One
person operates the repo.

## Decision
One Terraform state. `settings/default.yaml` holds what both share; each
`settings/environments/<environment>.yaml` holds what belongs to one. The files
are read side by side, never merged, and each environment names the project it
is served from (`project: web` or `project: lab`).

## Rejected alternatives
- **Workspaces or one state per environment:** duplicates the shared resources or
  needs cross-state references, for no gain at this size.

## Consequences
- One plan shows both environments; a change to shared settings affects both.
