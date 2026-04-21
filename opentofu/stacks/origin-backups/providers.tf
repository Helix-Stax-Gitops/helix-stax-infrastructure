# ==============================================================================
# providers.tf — origin-backups stack
#
# Credentials are passed via environment variables:
#   B2_APPLICATION_KEY_ID   — master application key ID
#   B2_APPLICATION_KEY      — master application key value
#
# Never set these in this file. Source from secrets-vault at runtime:
#   export B2_APPLICATION_KEY_ID=$(vault_fetch B2_MASTER_KEY_ID)
#   export B2_APPLICATION_KEY=$(vault_fetch B2_MASTER_APPLICATION_KEY)
# ==============================================================================

terraform {
  required_version = ">= 1.6"

  required_providers {
    b2 = {
      source  = "backblaze/b2"
      version = "~> 0.9"
    }
  }
}

# Provider reads B2_APPLICATION_KEY_ID and B2_APPLICATION_KEY from env.
# No credentials block needed — the provider respects these env vars natively.
provider "b2" {}
