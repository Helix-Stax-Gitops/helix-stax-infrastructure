# ==============================================================================
# origin-backups — Backblaze B2 bucket + scoped Restic key
#
# Provisions:
#   - Private B2 bucket "helixstax-origin-backups"
#   - Scoped application key (writeFiles + listFiles + readFiles + listBuckets)
#     INTENTIONALLY excludes deleteFiles for immutability guard
#   - 90-day retention (days_from_hiding_to_deleting)
#
# After apply, push outputs to Cloudflare Secrets Store:
#   B2_ORIGIN_ACCOUNT_ID    <- module.b2_origin.b2_key_id
#   B2_ORIGIN_APPLICATION_KEY <- module.b2_origin.b2_application_key_raw
#
# Credentials:
#   Passed via environment variables — never hardcoded here.
#   export B2_APPLICATION_KEY_ID=$B2_MASTER_KEY_ID
#   export B2_APPLICATION_KEY=$B2_MASTER_APPLICATION_KEY
# ==============================================================================

module "b2_origin" {
  source = "../../modules/backblaze-b2-bucket"

  bucket_name    = "helixstax-origin-backups"
  key_name       = "restic-origin"
  retention_days = 90
}
