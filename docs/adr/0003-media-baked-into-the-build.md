# 0003 — Media in a private bucket, copied into each build

- **Status:** Accepted · **Date:** 2026-11-23

## Context
Photos and audio must not live in the app repo, which is public. A public bucket
would serve them from a billed project to anyone (ADR-0001).

## Decision
A private bucket in the lab project (public access prevention enforced). Each
build copies it into `public/media/` and writes a gallery manifest
(`index.json`); the files are then served by Firebase Hosting like any other
static file. Only the build service account can read the bucket.

## Consequences
- A new photo needs a new deploy (a push or a re-run of the trigger).
- Whatever goes into the bucket becomes public on the site.
