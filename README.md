# cyber-archive-iac

Infrastructure as code for [Cyber-Archive](https://cyber-archive.web.app)
([app repo](https://github.com/lylyam/Cyber-Archive)), a static single-page app.
Terraform, driven by YAML settings, on Google Cloud.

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
all, and everything billed is private.

## Decisions

Each design choice is an ADR in [`docs/adr/`](docs/adr/):

| # | Decision |
|---|---|
| [0001](docs/adr/0001-web-and-lab-projects.md) | A web project without billing and a private lab project |
| [0002](docs/adr/0002-private-cloud-run-lab.md) | Cloud Run only as a private lab |
| [0003](docs/adr/0003-media-baked-into-the-build.md) | Media in a private bucket, copied into each build |
| [0004](docs/adr/0004-environments-in-one-state.md) | Both environments in one state |
| [0005](docs/adr/0005-central-state-and-quota-projects.md) | State in the central bucket; each project is its own quota project |
| [0006](docs/adr/0006-us-central1.md) | Every regional resource in us-central1 |
| [0007](docs/adr/0007-push-only-triggers.md) | Cloud Build triggers only on push, never on pull requests |
| [0008](docs/adr/0008-iac-owns-configuration.md) | The IaC owns the configuration; the pipeline only publishes |
| [0009](docs/adr/0009-public-repository.md) | A repository safe to publish |

## How it is built

Every `.tf` file reads its resources from the YAML settings: adding a bucket, a
service account or a trigger is a change in YAML, not in Terraform. IAM grants
accept only references to identities this repo manages (`$service_accounts:build`,
`$service_agents:cloud_build`, …), never a literal member, so `allUsers` or an
outside account cannot be granted anything from the settings.

| File | Manages |
|---|---|
| `versions.tf` | Terraform and provider versions, partial GCS backend |
| `providers.tf` | One provider per project, each its own quota project |
| `locals.tf` | Loads the YAML settings and resolves identity references |
| `apis.tf` | APIs of each project |
| `iam.tf` | Project-level roles, and default grants Google adds that are removed |
| `service_accounts.tf` | Workload service accounts (no keys) and who can act as them |
| `storage.tf` | Private media bucket (public access prevention enforced) |
| `secrets.tf` | Secret containers only; values are added by hand |
| `artifact_registry.tf` | Docker registry with cleanup policies |
| `run.tf` | Private Cloud Run dev service (no invoker role, 0 to 1 instances) |
| `firebase.hosting.tf` | Firebase on the web project and the Hosting site |
| `cloudbuild.tf` | GitHub connection, linked repository and push triggers |

| Settings | What |
|---|---|
| `settings/default.yaml` | What both environments share |
| `settings/environments/{prod,dev}.yaml` | What belongs to one environment |
| `settings/settings.schema.json` | Contract of the settings files |
| `settings/template.yaml` | Worked example of every key (Terraform never reads it) |

The two projects themselves are created and governed (billing, budgets, owners)
by a separate, private bootstrap repo, which also holds the central state bucket.
This repo manages what lives inside them.

## Usage

Requires Terraform 1.17 and `gcloud auth application-default login` with an account
that owns both projects.

```sh
cp backend.hcl.example backend.hcl   # fill in the state bucket
terraform init -backend-config=backend.hcl
terraform plan
terraform apply
```

Two steps happen outside Terraform, once:

- Install the Cloud Build GitHub App on the app repository and put its
  installation ID in `github_connections` (`settings/default.yaml`).
- Add the GitHub token as a version of the secret container, so it never
  reaches the repo or the state:
  `gcloud secrets versions add cyber-archive-github-token --data-file=-`

## Checks

[`.github/workflows/iac-checks.yml`](.github/workflows/iac-checks.yml) runs on
every push to `main` and every pull request: `terraform fmt -check`,
`terraform validate` (without a backend) and a Checkov security scan. Every
skipped Checkov rule carries its reason next to the resource. The workflow holds
no cloud credentials, so a pull request from anyone cannot touch the
infrastructure.

## Security

- No credentials, keys, state or backend values are committed. No service
  account key exists at all.
- CI runs with **no GCP credentials**.
- Cloud Build runs only on pushes to `main` and `dev`, never on pull requests.
- Project IDs and numbers and resource names are public by design: they grant
  nothing without an authorized identity (ADR-0009).

## License

[MIT](LICENSE).
