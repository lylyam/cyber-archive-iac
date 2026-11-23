# ===================================================================
# SERVICE ACCOUNTS
# ===================================================================
# Service accounts of the workloads and the roles granted on them, from YAML.
# All of them live in the lab project; the build account is also granted one
# role in the web project (iam.tf). None has a key: Cloud Build and Cloud Run
# act as them through their managed identities (ADR-0009).
#
# YAML structure (settings/default.yaml and settings/environments/<environment>.yaml):
#   service_accounts:
#     <account_key>:                     # Shared: <base_name>-<key>; per environment: <base_name>-<key><name_suffix>
#       display_name: "..."              # Default: the account ID
#       description: "..."               # Default: none
#       iam:                             # Roles granted ON this account. Default {}
#         <role>: ["$service_accounts:<key>"]
#
# References: $service_accounts:<key> for a shared account and
# $service_accounts:<environment>/<key> for one of an environment.
locals {
  # Shared accounts, keyed by their YAML key and named <base_name>-<key>
  _shared_service_accounts = {
    for account_key, account in try(local.settings.service_accounts, {}) :
    account_key => merge(account, { account_id = "${local.settings.base_name}-${account_key}" })
  }

  # Per-environment accounts, keyed <environment>/<key> and named <base_name>-<key><name_suffix>
  _environment_service_accounts = merge([
    for environment_key, environment in local.environments : {
      for account_key, account in try(environment.service_accounts, {}) :
      "${environment_key}/${account_key}" => merge(account, {
        account_id = "${local.settings.base_name}-${account_key}${environment.name_suffix}"
      })
    }
  ]...)

  # Every managed account, keyed as its references name it
  service_accounts = merge(local._shared_service_accounts, local._environment_service_accounts)

  # Member of each managed account, keyed by its reference
  service_account_member_by_reference = {
    for account_key, account in google_service_account.workload :
    "$service_accounts:${account_key}" => account.member
  }

  # Resource ID of each managed account, keyed by its reference
  service_account_id_by_reference = {
    for account_key, account in google_service_account.workload :
    "$service_accounts:${account_key}" => account.id
  }

  # Roles granted on each account, one entry per account and role
  _service_account_role_grants = flatten([
    for account_key, account in local.service_accounts : [
      for role, members in try(account.iam, {}) :
      { account_key = account_key, role = role, members = members }
    ]
  ])

  # One grant per account, role and member, keyed <account>/<role>/<reference>
  service_account_iam_members = merge([
    for role_grant in local._service_account_role_grants : {
      for member in role_grant.members :
      "${role_grant.account_key}/${role_grant.role}/${member}" => {
        account_key = role_grant.account_key
        role        = role_grant.role
        member      = local.member_by_reference[member]
      }
    }
  ]...)
}

resource "google_service_account" "workload" {
  for_each = local.service_accounts

  project      = local.settings.projects.lab.id
  account_id   = each.value.account_id
  display_name = try(each.value.display_name, each.value.account_id)
  description  = try(each.value.description, null)
}

resource "google_service_account_iam_member" "grant" {
  for_each = local.service_account_iam_members

  service_account_id = google_service_account.workload[each.value.account_key].name
  role               = each.value.role
  member             = each.value.member
}
