variable "function_name" {
  type        = string
  description = "Lambda function name."
}

variable "handler" {
  type        = string
  description = "Lambda handler."
}

variable "runtime" {
  type        = string
  description = "Lambda runtime."
}

variable "s3_bucket" {
  type        = string
  description = "S3 bucket containing the deployment package."
  default     = null
}

variable "s3_key" {
  type        = string
  description = "S3 key of the deployment package."
  default     = null
}

variable "s3_object_version" {
  type        = string
  description = "S3 object version for the deployment package."
  default     = null
}

variable "filename" {
  type        = string
  description = "Local filename of the deployment package."
  default     = null
}

variable "source_code_hash" {
  type        = string
  description = "Base64-encoded SHA256 hash of the package."
  default     = null
}

variable "timeout" {
  type        = number
  description = "Lambda timeout in seconds."
  default     = 30
}

variable "memory_size" {
  type        = number
  description = "Lambda memory size in MB."
  default     = 256
}

variable "environment_vars" {
  type        = map(string)
  description = "Environment variables for the Lambda function."
  default     = {}
}

variable "extra_policy_json" {
  type        = list(string)
  description = "Additional IAM policy documents (JSON) to attach."
  default     = []
}

