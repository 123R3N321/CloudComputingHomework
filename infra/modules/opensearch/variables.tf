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
  description = "OpenSearch instance type."
}

variable "instance_count" {
  type        = number
  description = "OpenSearch instance count."
}

variable "volume_size" {
  type        = number
  description = "EBS volume size in GiB."
}

