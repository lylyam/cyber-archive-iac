# cyber-archive-iac

Infrastructure as code for [Cyber-Archive](https://cyber-archive.web.app), a static
single-page app. Terraform, driven by YAML settings, on Google Cloud.

## Design in one picture

```
WEB PROJECT (no billing, Firebase Spark)      LAB PROJECT (billed, nothing public)
  Firebase Hosting site "cyber-archive"         private media bucket
  = cyber-archive.web.app  ◄── firebase deploy ─┐  Artifact Registry
                                                │  Cloud Build (push triggers)
                                                │  private Cloud Run "dev" service
push main ─► Cloud Build: media ─► npm build ─► firebase deploy
push dev  ─► Cloud Build: media ─► docker build ─► Cloud Run dev (owner only)
```

The main constraint is cost: **public traffic must never be able to create a
charge.** The public site therefore lives in a project with no billing account at
all, and everything billed is private. See [docs/adr/](docs/adr/) for each decision.

## Layout

| Path | What |
|---|---|
| `versions.tf`, `providers.tf` | Versions, partial GCS backend, one provider per project |
| `locals.tf` | Loads the YAML settings |
| `apis.tf` | APIs of each project |
| `settings/default.yaml` | What both environments share |
| `settings/environments/{prod,dev}.yaml` | What belongs to one environment |
| `settings/settings.schema.json` | Contract of the settings files; `template.yaml` is a worked example |

The two projects are created and governed (billing, budgets, owners) by a separate,
private bootstrap repo. This repo manages what lives inside them.

## Usage

Requires Terraform 1.17 and `gcloud auth application-default login` with an account
that owns both projects.

```sh
cp backend.hcl.example backend.hcl   # fill in the state bucket
terraform init -backend-config=backend.hcl
terraform plan
```

## Security

- No credentials, keys, state or backend values are committed.
- CI runs format, validate and a security scan with **no GCP credentials**.
- Cloud Build runs only on pushes to `main` and `dev`, never on pull requests.
- Project IDs and resource names are public by design: they grant nothing without an
  authorized identity.
