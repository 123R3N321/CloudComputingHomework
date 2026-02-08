variable "name" {
  type        = string
  description = "Rule name."
}

variable "schedule" {
  type        = string
  description = "Schedule expression."
}

variable "lambda_arn" {
  type        = string
  description = "Lambda ARN to invoke."
}

