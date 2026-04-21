# ==============================================================================
# variables.tf — backblaze-b2-bucket module
# ==============================================================================

variable "bucket_name" {
  description = "Globally unique B2 bucket name."
  type        = string
}

variable "key_name" {
  description = "Human-readable name for the scoped application key."
  type        = string
  default     = "restic-backup"
}

variable "retention_days" {
  description = "Days after a file is hidden (soft-deleted) before B2 permanently deletes it. Effectively controls retention for replaced/deleted objects."
  type        = number
  default     = 90
}
