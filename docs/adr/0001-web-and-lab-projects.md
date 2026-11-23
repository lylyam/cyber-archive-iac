# 0001 — A web project without billing and a private lab project

- **Status:** Accepted · **Date:** 2026-11-23

## Context
The site is public. On a billed project, public traffic (or abuse) can create a
charge, and budgets only send emails: they do not stop spending. The hard limit
for this project is a worst case of 10 € in charges.

## Decision
Two projects, created by the bootstrap repo:
- `inesfuentes-cyber-archive-web`: **no billing account**. Firebase Hosting on the
  Spark plan serves the public site. A project without billing cannot be charged;
  over quota (10 GB storage, 360 MB/day transfer) the site pauses until the next day.
- `inesfuentes-cyber-archive-lab`: billed, with a 1 € budget. It holds everything
  that needs billing (Cloud Run, Artifact Registry, Cloud Build, Storage), and
  nothing in it is public.

## Rejected alternatives
- **One billed project with a public Cloud Run service:** traffic decides the bill.
- **One project without billing:** Spark has no Cloud Run, Cloud Build or Storage.

## Consequences
- Two project slots instead of one. Both can be deleted later to move the site to
  another host.
- The web project must never get a billing account: checked with
  `gcloud billing projects describe` after every change that touches it.
