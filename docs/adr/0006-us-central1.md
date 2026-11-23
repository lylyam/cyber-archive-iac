# 0006 — Every regional resource in us-central1

- **Status:** Accepted · **Date:** 2026-11-23

## Context
The Cloud Storage Always Free tier (5 GB) only applies in `us-east1`, `us-west1`
and `us-central1`. Artifact Registry, Cloud Run and Cloud Build free tiers are not
regional, but keeping everything together avoids cross-region traffic.

## Decision
`region_name: us-central1` for every regional resource.

## Consequences
- Slightly higher latency for the dev service from Europe, which does not matter
  for a private lab. The public site is on Firebase's global CDN.
