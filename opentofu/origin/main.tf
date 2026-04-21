# ==============================================================================
# Origin Composition — OpenTofu root module for OVH origin (GitLab CE host)
#
# Manages:
#   - Backblaze B2 bucket + scoped application key for Restic backups
#
# Providers required:
#   - backblaze/b2  (env: B2_APPLICATION_KEY_ID, B2_APPLICATION_KEY)
#
# Run from this directory:
#   cd opentofu/origin
#   export B2_APPLICATION_KEY_ID=<master key id>
#   export B2_APPLICATION_KEY=<master key>
#   tofu init
#   tofu plan -out=b2.plan
#   tofu apply b2.plan
#
# After apply, extract scoped key:
#   tofu output -raw b2_key_id
#   tofu output -raw b2_application_key_raw   # requires -raw to unwrap sensitive
#   tofu output -raw b2_bucket_name
# ==============================================================================

terraform {
  required_version = ">= 1.5.0"

  required_providers {
    b2 = {
      source  = "backblaze/b2"
      version = "~> 0.9"
    }
  }
}

# Provider reads credentials from environment variables:
#   B2_APPLICATION_KEY_ID  — master account key ID
#   B2_APPLICATION_KEY     — master account application key
provider "b2" {}

# ---- B2 Bucket + Scoped Key --------------------------------------------------

module "origin_backup" {
  source = "../modules/backblaze-b2-bucket"

  bucket_name    = "helixstax-origin-backups"
  key_name       = "restic-origin"
  retention_days = 90
}

# ---- Outputs (consumed by post-apply secret-push script) -------------------

output "b2_bucket_name" {
  description = "Name of the B2 bucket created for origin backups."
  value       = module.origin_backup.bucket_name
}

output "b2_bucket_id" {
  description = "B2 bucket ID."
  value       = module.origin_backup.bucket_id
}

output "b2_key_id" {
  description = "Scoped application key ID (non-sensitive)."
  value       = module.origin_backup.b2_key_id
}

output "b2_application_key_raw" {
  description = "Scoped application key value (sensitive — push to secrets-vault immediately)."
  value       = module.origin_backup.b2_application_key_raw
  sensitive   = true
}
