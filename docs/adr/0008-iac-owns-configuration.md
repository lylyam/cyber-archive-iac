# 0008 — The IaC owns the configuration; the pipeline only publishes

- **Status:** Accepted · **Date:** 2026-11-23

## Context
Both Terraform and the pipeline touch the same services: Cloud Run revisions and
Firebase Hosting releases.

## Decision
- Terraform declares every resource and its settings: the Hosting site, the
  Cloud Run service (scaling, identity, access), the registry, the bucket, the
  triggers and every permission.
- The pipeline only publishes: a new image tag on Cloud Run, a new release on
  Hosting. Terraform ignores those two values.
- The build service account holds only what publishing needs, so a compromised
  build cannot change permissions, billing or other projects.

## Consequences
- A change of configuration is a commit here, reviewed in a plan; never a click
  in the console or a flag in the pipeline.
