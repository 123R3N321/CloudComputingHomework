variable "bucket_name" {
  type        = string
  description = "Name of the S3 bucket for website hosting."
}

variable "index_document" {
  type        = string
  description = "Index document."
}

variable "error_document" {
  type        = string
  description = "Error document."
}

variable "source_dir" {
  type        = string
  description = "Local directory to sync to the website bucket."
  default     = null
}

variable "api_invoke_url" {
  type        = string
  description = "API Gateway invoke URL for frontend config."
  default     = null
}

variable "allow_public_policy" {
  type        = bool
  description = "Allow account-level public bucket policies."
  default     = true
}

