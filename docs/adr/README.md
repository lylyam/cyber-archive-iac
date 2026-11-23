# Architecture decision records

| # | Decision |
|---|---|
| [0001](0001-web-and-lab-projects.md) | A web project without billing and a private lab project |
| [0002](0002-private-cloud-run-lab.md) | Cloud Run only as a private lab |
| [0003](0003-media-baked-into-the-build.md) | Media in a private bucket, copied into each build |
| [0004](0004-environments-in-one-state.md) | Both environments in one state |
| [0005](0005-central-state-and-quota-projects.md) | State in the central bucket; each project is its own quota project |
| [0006](0006-us-central1.md) | Every regional resource in us-central1 |
| [0007](0007-push-only-triggers.md) | Cloud Build triggers only on push, never on pull requests |
| [0008](0008-iac-owns-configuration.md) | The IaC owns the configuration; the pipeline only publishes |
| [0009](0009-public-repository.md) | A repository safe to publish |
