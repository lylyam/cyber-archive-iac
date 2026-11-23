# ===================================================================
# VERSIONS AND STATE
# ===================================================================
# Terraform and provider versions, and the remote state. The state lives in a
# central bucket of a governance project, under its own prefix. The backend is
# partial on purpose: its values come from backend.hcl, which is not in git
# (see backend.hcl.example and ADR-0005).
terraform {
  required_version = "~> 1.17.0"

  backend "gcs" {}

  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 8.10"
    }
    # Firebase Hosting resources exist only in the beta provider
    google-beta = {
      source  = "hashicorp/google-beta"
      version = "~> 8.10"
    }
  }
}
