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

