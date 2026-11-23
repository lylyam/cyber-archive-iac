# 0002 — Cloud Run only as a private lab

- **Status:** Accepted · **Date:** 2026-11-23

## Context
Production is static files on Firebase Hosting (ADR-0001). The container image
(nginx) still deserves to be built and run in the cloud, to learn and to show it.

## Decision
One Cloud Run service, `cyber-archive-app-dev`, in the lab project:
- **no `allUsers` invoker**: only the project owner can open it, through
  `gcloud run services proxy`;
- minimum 0 and maximum 1 instance;
- a runtime service account with no roles (nginx calls no Google API).

## Why it cannot create a cost
- Requests denied by IAM are not billed (Cloud Run pricing).
- Idle instances that are not minimum instances are not charged.
- Owner traffic is far below the free tier (2M requests, 180,000 vCPU-s and
  360,000 GiB-s per month per billing account).

## Consequences
- Nobody else can see the dev environment; that is the point.
