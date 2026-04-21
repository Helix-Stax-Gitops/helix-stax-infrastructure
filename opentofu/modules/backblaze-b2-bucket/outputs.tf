# ==============================================================================
# outputs.tf — backblaze-b2-bucket module
# ==============================================================================

output "bucket_name" {
  description = "Name of the B2 bucket created."
  value       = b2_bucket.this.bucket_name
}

output "bucket_id" {
  description = "B2 bucket ID."
  value       = b2_bucket.this.bucket_id
}

output "b2_key_id" {
  description = "Application Key ID (non-sensitive — safe to store in plaintext config)."
  value       = b2_application_key.this.application_key_id
}

output "b2_application_key_raw" {
  description = "Application Key value (sensitive — store in secrets manager, never in git)."
  value       = b2_application_key.this.application_key
  sensitive   = true
}
