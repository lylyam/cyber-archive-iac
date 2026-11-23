# ===================================================================
# CLOUD BUILD
# ===================================================================
# GitHub connections (2nd gen) in the lab project, their linked repositories
# and the push triggers of each environment, from YAML. The connection points
# at the token secret by name: Terraform never reads its value.
#
# Push triggers only, never pull request triggers: a pull request from a fork
# would run its own build file with the build account (ADR-0007). This file
# has no code path that creates any other kind of trigger.
#
# YAML structure (settings/default.yaml):
#   github_connections:                  # Default {}
#     <connection_id>:                   # Named after the GitHub account
#       app_installation_id: 12345678    # Cloud Build GitHub App installation
#       oauth_token_secret: "$secrets:<key>"  # Latest version is used
#       repositories:                    # Repository ID => remote URI
#         <repository_id>: "https://github.com/<owner>/<repo>.git"
#
# YAML structure (settings/environments/<environment>.yaml):
#   build_triggers:                      # Default {}
#     <trigger_key>:                     # Named <base_name>-<key><name_suffix>
#       repository: "$github_repositories:<connection>/<repository>"
#       branch: "^main$"                 # Branch regex
#       build_file: "cloudbuild.yaml"
#       ignored_files: ["docs/**"]       # Changes only here start no build. Default []
#       service_account: "$service_accounts:<key>"  # Identity the build runs as
locals {
  # Every GitHub connection, keyed by connection ID
  github_connections = try(local.settings.github_connections, {})

  # Repositories linked through each connection, keyed <connection>/<repository>
  github_repositories = merge([
    for connection_id, connection in local.github_connections : {
      for repository_id, remote_uri in try(connection.repositories, {}) :
      "${connection_id}/${repository_id}" => {
        connection_id = connection_id
        repository_id = repository_id
        remote_uri    = remote_uri
      }
    }
  ]...)

  # Resource ID of each linked repository, keyed by its reference
  github_repository_id_by_reference = {
    for repository_key, repository in google_cloudbuildv2_repository.github :
    "$github_repositories:${repository_key}" => repository.id
  }

  # Every trigger with its defaults resolved, keyed <environment>/<key>
  build_triggers = merge([
    for environment_key, environment in local.environments : {
      for trigger_key, trigger in try(environment.build_triggers, {}) :
      "${environment_key}/${trigger_key}" => {
        name            = "${local.settings.base_name}-${trigger_key}${environment.name_suffix}"
        repository      = trigger.repository
        branch          = trigger.branch
        build_file      = trigger.build_file
        ignored_files   = try(trigger.ignored_files, [])
        service_account = trigger.service_account
      }
    }
  ]...)
}

resource "google_cloudbuildv2_connection" "github" {
  for_each = local.github_connections

  project  = local.settings.projects.lab.id
  location = local.settings.region_name
  name     = each.key

  github_config {
    app_installation_id = each.value.app_installation_id
    authorizer_credential {
      oauth_token_secret_version = "${local.secret_id_by_reference[each.value.oauth_token_secret]}/versions/latest"
    }
  }

  # The Cloud Build service agent must be able to read the token first
  depends_on = [google_secret_manager_secret_iam_member.grant]
}

resource "google_cloudbuildv2_repository" "github" {
  for_each = local.github_repositories

  project           = local.settings.projects.lab.id
  location          = local.settings.region_name
  parent_connection = google_cloudbuildv2_connection.github[each.value.connection_id].name
  name              = each.value.repository_id
  remote_uri        = each.value.remote_uri
}

resource "google_cloudbuild_trigger" "push" {
  for_each = local.build_triggers

  project         = local.settings.projects.lab.id
  location        = local.settings.region_name
  name            = each.value.name
  filename        = each.value.build_file
  ignored_files   = each.value.ignored_files
  service_account = local.service_account_id_by_reference[each.value.service_account]

  repository_event_config {
    repository = local.github_repository_id_by_reference[each.value.repository]
    push {
      branch = each.value.branch
    }
  }
}
