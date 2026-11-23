# ===================================================================
# BUCKETS
# ===================================================================
# Private buckets of the lab project, keyed by their (global) name. Nothing in
# them is public: public access prevention is enforced, so a request without a
# role on the bucket gets 403 whatever its IAM says (ADR-0003). Read access is
# granted to the build service account when it exists.
#
# YAML structure (settings/default.yaml):
#   buckets:                               # Default {}
#     <bucket_name>: {}                    # Global name, the key is the name
#
# Always Free covers 5 GB of Standard storage in us-central1 (ADR-0006).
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
