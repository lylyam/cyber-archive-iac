# ===================================================================
# ARTIFACT REGISTRY
# ===================================================================
# Docker repositories of the lab project and the roles granted on them, from
# YAML. Old images are deleted so the repository stays inside the 0.5 GB of the
# free tier.
#
# YAML structure (settings/default.yaml):
#   artifact_registries:                 # Default {}
#     <repository_id>:                   # In region_name
#       keep_most_recent: 2              # Versions kept; every other one is deleted
#       iam:                             # Roles granted on this repository. Default {}
#         <role>: ["$service_accounts:<key>"]
locals {
  # Roles granted on each repository, one entry per repository and role
  _artifact_registry_role_grants = flatten([
    for repository_id, repository in try(local.settings.artifact_registries, {}) : [
      for role, members in try(repository.iam, {}) :
      { repository_id = repository_id, role = role, members = members }
    ]
  ])

  # One grant per repository, role and member, keyed <repository>/<role>/<reference>
  artifact_registry_iam_members = merge([
    for role_grant in local._artifact_registry_role_grants : {
      for member in role_grant.members :
      "${role_grant.repository_id}/${role_grant.role}/${member}" => {
        repository_id = role_grant.repository_id
        role          = role_grant.role
        member        = local.member_by_reference[member]
      }
    }
  ]...)
}

resource "google_artifact_registry_repository" "docker" {
  #checkov:skip=CKV_GCP_84:A KMS key is billed monthly; Google-managed encryption covers images of a public site
  for_each = try(local.settings.artifact_registries, {})

  project       = local.settings.projects.lab.id
  location      = local.settings.region_name
  repository_id = each.key
  format        = "DOCKER"
  labels        = local.shared_labels

  # Scanning is billed per image; this repo holds only its own nginx builds
  vulnerability_scanning_config {
    enablement_config = "DISABLED"
  }

  # A keep policy wins over any delete policy that matches the same version, so
  # the two together delete everything except the most recent versions. Cleanup
  # runs about once a day: for a few hours there can be one image more.
  cleanup_policies {
    id     = "keep-most-recent"
    action = "KEEP"
    most_recent_versions {
      keep_count = each.value.keep_most_recent
    }
  }

  cleanup_policies {
    id     = "delete-the-rest"
    action = "DELETE"
    condition {
      tag_state = "ANY"
    }
  }
}

resource "google_artifact_registry_repository_iam_member" "grant" {
  for_each = local.artifact_registry_iam_members

  project    = local.settings.projects.lab.id
  location   = google_artifact_registry_repository.docker[each.value.repository_id].location
  repository = google_artifact_registry_repository.docker[each.value.repository_id].name
  role       = each.value.role
  member     = each.value.member
}
