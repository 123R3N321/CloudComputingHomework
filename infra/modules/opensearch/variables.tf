variable "domain_name" {
  type        = string
  description = "OpenSearch domain name."
}

variable "engine_version" {
  type        = string
  description = "OpenSearch engine version."
}

variable "instance_type" {
  type        = string
  description = "Instance type."
}

variable "volume_size" {
  type        = number
  description = "EBS volume size."
}

variable "master_user_name" {
  type        = string
  description = "Master user name."
}

variable "master_user_password" {
  type        = string
  description = "Master user password."
  sensitive   = true
}

variable "account_id" {
  type        = string
  description = "AWS account ID for access policy."
}

