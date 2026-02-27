variable "name" {
  type        = string
  description = "API Gateway name."
}

variable "stage_name" {
  type        = string
  description = "Stage name."
}

variable "region" {
  type        = string
  description = "AWS region for invoke URL."
}

variable "swagger_template" {
  type        = string
  description = "Path to swagger template file."
}

variable "swagger_vars" {
  type        = map(string)
  description = "Template variables to inject into swagger."
  default     = {}
}

