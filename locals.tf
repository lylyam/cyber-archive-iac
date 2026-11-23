# ===================================================================
# SETTINGS
# ===================================================================
# Loads the YAML settings. settings/default.yaml holds what both environments
# share; each file in settings/environments/ holds what belongs to one
# environment. Both environments live in one state, so the files are read side
# by side, never merged over each other (ADR-0004).
#
# YAML structure (settings/default.yaml):
#   projects:
#     web:                                  # Website only, no billing
#       id: "inesfuentes-cyber-archive-web"
#       number: "815876108488"
#       apis: []                            # See apis.tf
#     lab:                                  # Everything else, billed
#       id: "inesfuentes-cyber-archive-lab"
#       number: "725141262163"
#       apis: []
#   region_name: "us-central1"              # Region of every regional resource
#   base_name: "cyber-archive"              # First part of every derived name
#   labels:                                 # On every resource that takes labels
#     app: "cyber-archive"
#
# YAML structure (settings/environments/<environment>.yaml):
#   The file name is the environment key (prod, dev).
#   project: "web"                          # Key in projects: where it is served
#   name_suffix: "-dev"                     # Appended to derived names; "" in prod
locals {
  # Shared settings
  settings = yamldecode(file("${path.module}/settings/default.yaml"))

  # Settings of each environment, keyed by file name without extension
  _environments_dir = "${path.module}/settings/environments"
  environments = {
    for environment_file in fileset(local._environments_dir, "*.yaml") :
    trimsuffix(environment_file, ".yaml") => yamldecode(file("${local._environments_dir}/${environment_file}"))
  }

  # Labels of the resources both environments share, and of each environment's own
  shared_labels = merge(try(local.settings.labels, {}), { env = "shared" })
  labels_by_environment = {
    for environment_key, environment in local.environments :
    environment_key => merge(try(local.settings.labels, {}), { env = environment_key })
  }

  # Service agents Google manages for an API in the lab project
  service_agent_member_by_reference = {
    "$service_agents:cloud_build" = "serviceAccount:service-${local.settings.projects.lab.number}@gcp-sa-cloudbuild.iam.gserviceaccount.com"
  }

  # Default identities Google creates in the lab project
  default_service_account_member_by_reference = {
    "$default_service_accounts:compute"     = "serviceAccount:${local.settings.projects.lab.number}-compute@developer.gserviceaccount.com"
    "$default_service_accounts:cloud_build" = "serviceAccount:${local.settings.projects.lab.number}@cloudbuild.gserviceaccount.com"
  }

  # Every member an IAM grant may name, keyed by its reference. Grants accept
  # only references, never a literal member: allUsers, allAuthenticatedUsers or
  # an outside account cannot be granted anything from YAML.
  member_by_reference = merge(
    local.service_account_member_by_reference,
    local.service_agent_member_by_reference,
    local.default_service_account_member_by_reference,
  )
}
