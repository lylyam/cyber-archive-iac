# Changelog

## Unreleased

### Added
- Repository skeleton: versions, partial GCS backend, one provider per project,
  YAML settings with schema and template, CI static checks.
- APIs of the web project (Firebase, Firebase Hosting) and of the lab project
  (Artifact Registry, Cloud Build, IAM, Logging, Cloud Run, Secret Manager, Storage).
- Private media bucket in the lab project.
- Firebase on the web project and the `cyber-archive` Hosting site.
- Build and dev runtime service accounts, the Docker registry with cleanup
  policies and the private Cloud Run dev service.
- Secret container for the GitHub token of the Cloud Build connection.
- Cloud Build GitHub connection and push triggers for `main` and `dev`.
- ADRs 0001 to 0009.
- MIT license.

### Changed
- `roles/editor` removed from the Compute default service account and
  `roles/cloudbuild.builds.builder` from the legacy Cloud Build account.
