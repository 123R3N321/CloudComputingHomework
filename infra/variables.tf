variable "project_name" {
  type        = string
  description = "Project name for tagging and naming."
  default     = "cloud-hw1"
}

variable "environment" {
  type        = string
  description = "Environment name (dev/test/prod)."
  default     = "dev"
}

variable "region" {
  type        = string
  description = "AWS region."
  default     = "us-east-1"
}


variable "account_id" {
  type        = string
  description = "AWS account ID for access policies."
}

variable "swagger_template_path" {
  type        = string
  description = "Path to swagger template with placeholders for Lambda integration."
}

variable "api_stage_name" {
  type        = string
  description = "API Gateway stage name."
  default     = "prod"
}

variable "frontend_bucket_name" {
  type        = string
  description = "S3 bucket name for static website hosting."
}

variable "frontend_index_document" {
  type        = string
  description = "Index document for website hosting."
  default     = "index.html"
}

variable "frontend_error_document" {
  type        = string
  description = "Error document for website hosting."
  default     = "error.html"
}

variable "lambda_artifact_bucket" {
  type        = string
  description = "S3 bucket holding Lambda deployment artifacts."
}

variable "lambda_artifact_keys" {
  type        = map(string)
  description = "S3 keys for Lambda artifacts. Keys: lf0, lf1, lf2."
}

variable "lambda_runtime" {
  type        = string
  description = "Lambda runtime for all functions."
  default     = "python3.10"
}

variable "lex_bot_name" {
  type        = string
  description = "Lex V2 bot name."
  default     = "DiningConciergeBot"
}

variable "lex_locale" {
  type        = string
  description = "Lex bot locale."
  default     = "en_US"
}

variable "lex_child_directed" {
  type        = bool
  description = "Whether the Lex bot is child directed."
  default     = false
}

variable "lex_slot_type_ids" {
  type = map(string)
  description = "Slot type IDs for Lex slots (location, cuisine, dining_time, party_size, email)."
  default     = {}
}

variable "dynamodb_table_name" {
  type        = string
  description = "DynamoDB table name for Yelp restaurants."
  default     = "yelp-restaurants"
}

variable "sqs_queue_name" {
  type        = string
  description = "SQS queue name for dining requests."
  default     = "dining-requests"
}

variable "ses_email_identity" {
  type        = string
  description = "SES email identity to verify and use for sending."
}

variable "opensearch_domain_name" {
  type        = string
  description = "OpenSearch domain name."
  default     = "restaurants-search"
}

variable "opensearch_engine_version" {
  type        = string
  description = "OpenSearch engine version."
  default     = "OpenSearch_2.19"
}

variable "opensearch_instance_type" {
  type        = string
  description = "OpenSearch instance type."
  default     = "t3.small.search"
}

variable "opensearch_volume_size" {
  type        = number
  description = "EBS volume size for OpenSearch."
  default     = 10
}

variable "opensearch_master_user_name" {
  type        = string
  description = "OpenSearch master user name."
  default     = "master-user"
}

variable "opensearch_master_user_password" {
  type        = string
  description = "OpenSearch master user password."
  sensitive   = true
}

variable "scheduler_expression" {
  type        = string
  description = "EventBridge schedule expression for LF2."
  default     = "rate(1 minute)"
}
