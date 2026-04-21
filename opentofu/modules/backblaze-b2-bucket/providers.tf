# ==============================================================================
# providers.tf — backblaze-b2-bucket module
#
# Declares the required provider so that the parent root module can pass
# the configured b2 provider through. Without this declaration, tofu would
# try to instantiate a hashicorp/b2 provider (which doesn't exist).
# ==============================================================================

terraform {
  required_providers {
    b2 = {
      source  = "backblaze/b2"
      version = "~> 0.9"
    }
  }
}
