# ===================================================================
# FIREBASE HOSTING
# ===================================================================
# Firebase on the web project and one Hosting site per environment that
# declares one. The project has no billing (Spark plan), so traffic can never
# create a charge (ADR-0001). Terraform owns the sites; the pipeline only
# publishes releases to them (ADR-0008).
#
# YAML structure (settings/environments/<environment>.yaml):
#   hosting_site: "cyber-archive"   # Optional. Global site ID: <id>.web.app
locals {
  # Site ID of each environment served by Firebase Hosting
  hosting_site_by_environment = {
    for environment_key, environment in local.environments :
    environment_key => environment.hosting_site
    if try(environment.hosting_site, null) != null
  }
}

# Adds Firebase to the project. Removing it from code only drops it from the
# state: Firebase cannot be taken off a project.
resource "google_firebase_project" "web" {
  provider = google-beta.web

  project = local.settings.projects.web.id

  depends_on = [google_project_service.web]
}

# Besides the default site Firebase creates (named after the project ID)
resource "google_firebase_hosting_site" "site" {
  provider = google-beta.web
  for_each = local.hosting_site_by_environment

  project = google_firebase_project.web.project
  site_id = each.value
}
