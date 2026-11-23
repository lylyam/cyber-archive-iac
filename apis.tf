# ===================================================================
# APIS
# ===================================================================
# APIs this repo depends on, per project, from YAML. The base APIs every
# project needs before this repo can manage it (cloudresourcemanager,
# serviceusage) are enabled by the bootstrap repo, not here.
#
# YAML structure (settings/default.yaml):
#   projects:
#     <project_key>:
#       apis:                              # Default []
#         - "run.googleapis.com"           # One google_project_service each
#
# One resource per project because each one goes through its own provider,
# and a provider cannot be chosen per for_each instance.

# Taking an API out of the YAML must never disable it: resources that depend on
# it could break, and enabling an API costs nothing.
resource "google_project_service" "lab" {
  for_each = toset(try(local.settings.projects.lab.apis, []))

  project            = local.settings.projects.lab.id
  service            = each.value
  disable_on_destroy = false
}

resource "google_project_service" "web" {
  provider = google.web
  for_each = toset(try(local.settings.projects.web.apis, []))

  project            = local.settings.projects.web.id
  service            = each.value
  disable_on_destroy = false
}
