# ==============================================================================
# outputs.tf — origin-backups stack
#
# After apply, capture outputs and push to Cloudflare Secrets Store:
#
#   SCOPED_KEY_ID=$(tofu output -raw b2_key_id)
#   SCOPED_APP_KEY=$(tofu output -raw b2_application_key_raw)
#
#   cd ../../../shared/cloudflare-workers/secrets-vault
#   npx wrangler secrets-store secret update 76b8b700e1a544659920dc3a843f9626 \
#     --name B2_ORIGIN_ACCOUNT_ID --value "$SCOPED_KEY_ID" --scopes workers --remote
#   npx wrangler secrets-store secret update 76b8b700e1a544659920dc3a843f9626 \
#     --name B2_ORIGIN_APPLICATION_KEY --value "$SCOPED_APP_KEY" --scopes workers --remote
# ==============================================================================

output "bucket_name" {
  description = "Name of the B2 bucket provisioned."
  value       = module.b2_origin.bucket_name
}

output "bucket_id" {
  description = "B2 bucket ID."
  value       = module.b2_origin.bucket_id
}

output "b2_key_id" {
  description = "Scoped application key ID (non-sensitive — push to B2_ORIGIN_ACCOUNT_ID in secrets-vault)."
  value       = module.b2_origin.b2_key_id
}

output "b2_application_key_raw" {
  description = "Scoped application key value (sensitive — push to B2_ORIGIN_APPLICATION_KEY in secrets-vault)."
  value       = module.b2_origin.b2_application_key_raw
  sensitive   = true
}
