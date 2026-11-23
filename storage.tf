# ===================================================================
# BUCKETS
# ===================================================================
# Private buckets of the lab project, keyed by their (global) name. Nothing in
# them is public: public access prevention is enforced, so a request without a
# role on the bucket gets 403 whatever its IAM says (ADR-0003).
#
# YAML structure (settings/default.yaml):
#   buckets:                               # Default {}
#     <bucket_name>:                       # Global name, the key is the name
#       iam:                               # Roles granted on this bucket. Default {}
#         <role>: ["$service_accounts:<key>"]
#
# Always Free covers 5 GB of Standard storage in us-central1 (ADR-0006).
locals {
  # Roles granted on each bucket, one entry per bucket and role
  _bucket_role_grants = flatten([
    for bucket_name, bucket in try(local.settings.buckets, {}) : [
      for role, members in try(bucket.iam, {}) :
      { bucket_name = bucket_name, role = role, members = members }
    ]
  ])

  # One grant per bucket, role and member, keyed <bucket>/<role>/<reference>
  bucket_iam_members = merge([
    for role_grant in local._bucket_role_grants : {
      for member in role_grant.members :
      "${role_grant.bucket_name}/${role_grant.role}/${member}" => {
        bucket_name = role_grant.bucket_name
        role        = role_grant.role
        member      = local.member_by_reference[member]
      }
    }
  ]...)
}

resource "google_storage_bucket" "bucket" {
  #checkov:skip=CKV_GCP_62:Access logs need a second bucket and Cloud Logging covers admin activity
  #checkov:skip=CKV_GCP_78:Versioning would keep old copies; the originals stay on the operator's disk
  for_each = try(local.settings.buckets, {})

  name     = each.key
  project  = local.settings.projects.lab.id
  location = upper(local.settings.region_name)
  labels   = local.shared_labels

  storage_class               = "STANDARD" # The only class in Always Free
  uniform_bucket_level_access = true       # IAM only, no per-object ACLs
  public_access_prevention    = "enforced" # Refuses allUsers and allAuthenticatedUsers

  # Deleting the bucket fails while it holds objects: media is never lost by a plan
  force_destroy = false
}

resource "google_storage_bucket_iam_member" "grant" {
  for_each = local.bucket_iam_members

  bucket = google_storage_bucket.bucket[each.value.bucket_name].name
  role   = each.value.role
  member = each.value.member
}
