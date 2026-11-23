# ===================================================================
# PROVIDERS
# ===================================================================
# Calls run with the operator's user credentials (ADC). A user credential needs
# a quota project, and the API being called must be enabled there. Each project
# is therefore its own quota project: billing_project names it and
# user_project_override sends it on every call (ADR-0005). The quota project
# only counts requests; it never moves cost to another project.

# The lab project: billed, private, holds everything except the website
provider "google" {
  project               = local.settings.projects.lab.id
  region                = local.settings.region_name
  user_project_override = true
  billing_project       = local.settings.projects.lab.id
}

# The web project: no billing (Firebase Spark plan), holds only the website
provider "google" {
  alias = "web"

  project               = local.settings.projects.web.id
  region                = local.settings.region_name
  user_project_override = true
  billing_project       = local.settings.projects.web.id
}

# The web project again, for the Firebase resources that are beta only
provider "google-beta" {
  alias = "web"

  project               = local.settings.projects.web.id
  region                = local.settings.region_name
  user_project_override = true
  billing_project       = local.settings.projects.web.id
}
