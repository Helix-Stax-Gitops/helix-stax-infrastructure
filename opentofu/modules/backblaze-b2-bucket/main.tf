# ==============================================================================
# Backblaze B2 Bucket + Scoped Application Key
#
# Creates:
#   - One private B2 bucket with lifecycle rules and object lock disabled
#   - One scoped application key with read/write access to the bucket
#     (no deleteFiles permission — immutability guard for backup data)
#
# Usage:
#   module "b2_origin" {
#     source      = "./modules/backblaze-b2-bucket"
#     bucket_name = "helixstax-origin-backups"
#     key_name    = "restic-origin"
#   }
# ==============================================================================

resource "b2_bucket" "this" {
  bucket_name = var.bucket_name
  bucket_type = "allPrivate"

  lifecycle_rules {
    # Transition to hidden (soft-delete) after retention days
    days_from_hiding_to_deleting = var.retention_days
    file_name_prefix             = ""
  }
}

resource "b2_application_key" "this" {
  key_name  = var.key_name
  bucket_ids = [b2_bucket.this.bucket_id]

  # Capabilities: read + write + list — NO deleteFiles
  # Backup jobs need readFiles, writeFiles, listBuckets, listFiles.
  # Excluding deleteFiles prevents accidental/ransomware deletion of backup data.
  capabilities = [
    "listBuckets",
    "listFiles",
    "readFiles",
    "writeFiles",
  ]
}
