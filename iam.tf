# ===================================================================
# PROJECT IAM
# ===================================================================
# Roles granted on each project, from YAML. Each member is added on its own
# (google_project_iam_member), so members not declared here are left alone:
# roles/owner stays with the bootstrap repo and Google service agents with
# Google. Least privilege: a project role only when no narrower resource can
# hold it.
#
# YAML structure (settings/default.yaml):
#   project_iam:                         # Default {}
#     <project_key>:                     # web or lab
#       <role>: ["$service_accounts:<key>"]
locals {
  # Roles granted on each project, one entry per project and role
  _project_role_grants = flatten([
    for project_key, roles in try(local.settings.project_iam, {}) : [
      for role, members in roles :
      { project_key = project_key, role = role, members = members }
    ]
  ])

  # One grant per project, role and member, keyed <project>/<role>/<reference>
  project_iam_members = merge([
    for role_grant in local._project_role_grants : {
      for member in role_grant.members :
      "${role_grant.project_key}/${role_grant.role}/${member}" => {
        project_key = role_grant.project_key
        role        = role_grant.role
        member      = local.member_by_reference[member]
      }
    }
  ]...)
}

# Grants Google adds on its own that this repo takes away, from YAML. Only the
# lab project: the web project has no Compute API, so no such grant exists.
#
# YAML structure (settings/default.yaml):
#   project_iam_removals:                # Default {}
#     lab:
#       <role>: ["$default_service_accounts:<key>"]
locals {
  # One removal per role and member, keyed <role>/<reference>
  lab_project_iam_removals = merge([
    for role, members in try(local.settings.project_iam_removals.lab, {}) : {
      for member in members :
      "${role}/${member}" => { role = role, member = local.member_by_reference[member] }
    }
  ]...)
}

# Removes the grant if present; destroying this resource never adds it back
resource "google_project_iam_member_remove" "lab" {
  for_each = local.lab_project_iam_removals

  project = local.settings.projects.lab.id
  role    = each.value.role
  member  = each.value.member
}

# One resource per project because each one goes through its own provider
resource "google_project_iam_member" "lab" {
  for_each = { for grant_key, grant in local.project_iam_members : grant_key => grant if grant.project_key == "lab" }

  project = local.settings.projects.lab.id
  role    = each.value.role
  member  = each.value.member
}

resource "google_project_iam_member" "web" {
  provider = google.web
  for_each = { for grant_key, grant in local.project_iam_members : grant_key => grant if grant.project_key == "web" }

  project = local.settings.projects.web.id
  role    = each.value.role
  member  = each.value.member
}
