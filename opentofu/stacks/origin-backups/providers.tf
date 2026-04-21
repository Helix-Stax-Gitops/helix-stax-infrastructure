# ==============================================================================
# providers.tf — origin-backups stack
#
# Remote State Backend: Cloudflare R2 (S3-compatible)
#   Bucket:   helixstax-tfstate
#   Key:      origin-backups/terraform.tfstate
#   Endpoint: https://<account_id>.r2.cloudflarestorage.com
#
# Backend credentials (must be exported before tofu init/plan/apply):
#   export AWS_ACCESS_KEY_ID=$(vault_fetch R2_TFSTATE_ACCESS_KEY_ID)
#   export AWS_SECRET_ACCESS_KEY=$(vault_fetch R2_TFSTATE_SECRET_ACCESS_KEY)
#
# B2 provider credentials (separate from R2 state backend):
#   export B2_APPLICATION_KEY_ID=$(vault_fetch B2_MASTER_KEY_ID)
#   export B2_APPLICATION_KEY=$(vault_fetch B2_MASTER_APPLICATION_KEY)
#
# To migrate local state -> R2 on first setup:
#   See scripts/migrate-state-to-r2.sh
# ==============================================================================

terraform {
  required_version = ">= 1.6"

  required_providers {
    b2 = {
      source  = "backblaze/b2"
      version = "~> 0.9"
    }
  }

  # ---------------------------------------------------------------------------
  # Cloudflare R2 remote backend (S3-compatible).
  #
  # R2 is used for state (not B2) so that state and backups are on separate
  # vendors — a B2 compromise cannot wipe both.
  #
  # skip_* flags are required for all non-AWS S3-compatible backends.
  # use_path_style is required for Cloudflare R2.
  #
  # The account_id placeholder below MUST be replaced with the real CF account
  # ID before running tofu init. It is safe to commit once replaced — it is
  # not a secret. The R2 endpoint is:
  #   https://<account_id>.r2.cloudflarestorage.com
  # ---------------------------------------------------------------------------
  backend "s3" {
    bucket = "helixstax-tfstate"
    key    = "origin-backups/terraform.tfstate"
    region = "auto"

    # Replace <CF_ACCOUNT_ID> with your actual Cloudflare account ID.
    # Find it at: https://dash.cloudflare.com -> right sidebar -> Account ID
    endpoints = {
      s3 = "https://42f97e2c5e87d93aa7b5399374aa4e77.r2.cloudflarestorage.com"
    }

    # Required for non-AWS S3-compatible backends
    skip_credentials_validation = true
    skip_region_validation      = true
    skip_requesting_account_id  = true
    skip_metadata_api_check     = true
    skip_s3_checksum            = true
    use_path_style              = true

    # Credentials injected via:
    #   AWS_ACCESS_KEY_ID     = R2_TFSTATE_ACCESS_KEY_ID  (from secrets-vault)
    #   AWS_SECRET_ACCESS_KEY = R2_TFSTATE_SECRET_ACCESS_KEY (from secrets-vault)
  }
}

# Provider reads B2_APPLICATION_KEY_ID and B2_APPLICATION_KEY from env.
# No credentials block needed — the provider respects these env vars natively.
provider "b2" {}
