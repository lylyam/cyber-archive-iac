# ===================================================================
# SECRETS
# ===================================================================
# Secret containers of the lab project and the roles granted on them, from
# YAML. Containers only: values are added by hand with `gcloud secrets
# versions add`, so no secret value ever reaches this repo or the state.
#
# YAML structure (settings/default.yaml):
#   secrets:                             # Default {}
#     <secret_key>:                      # Named <base_name>-<key>
#       iam:                             # Roles granted on this secret. Default {}
#         <role>: ["$service_accounts:<key>" or "$service_agents:<key>"]
#
# Replicated only in region_name: Always Free covers 6 active versions and
# 10,000 access operations a month.
locals {
  # Every secret, keyed by its YAML key and named <base_name>-<key>
  secrets = {
    for secret_key, secret in try(local.settings.secrets, {}) :
    secret_key => merge(secret, { secret_id = "${local.settings.base_name}-${secret_key}" })
  }

  # Roles granted on each secret, one entry per secret and role
  _secret_role_grants = flatten([
    for secret_key, secret in local.secrets : [
      for role, members in try(secret.iam, {}) :
      { secret_key = secret_key, role = role, members = members }
    ]
  ])

  # One grant per secret, role and member, keyed <secret>/<role>/<reference>
  secret_iam_members = merge([
    for role_grant in local._secret_role_grants : {
      for member in role_grant.members :
      "${role_grant.secret_key}/${role_grant.role}/${member}" => {
        secret_key = role_grant.secret_key
        role       = role_grant.role
        member     = local.member_by_reference[member]
      }
    }
  ]...)

  # Resource ID of each secret, keyed by its reference
  secret_id_by_reference = {
    for secret_key, secret in google_secret_manager_secret.secret :
    "$secrets:${secret_key}" => secret.id
  }
}

resource "google_secret_manager_secret" "secret" {
  for_each = local.secrets

  project   = local.settings.projects.lab.id
  secret_id = each.value.secret_id
  labels    = local.shared_labels

  replication {
    user_managed {
      replicas {
        location = local.settings.region_name
      }
    }
  }
}

resource "google_secret_manager_secret_iam_member" "grant" {
  for_each = local.secret_iam_members

  project   = local.settings.projects.lab.id
  secret_id = google_secret_manager_secret.secret[each.value.secret_key].secret_id
  role      = each.value.role
  member    = each.value.member
}
