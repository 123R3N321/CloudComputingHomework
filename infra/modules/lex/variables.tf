variable "bot_name" {
  type        = string
  description = "Lex bot name."
}

variable "locale" {
  type        = string
  description = "Bot locale."
}

variable "child_directed" {
  type        = bool
  description = "Whether the bot is child directed."
}

variable "lambda_hook_arn" {
  type        = string
  description = "Lambda ARN for Lex code hook."
}

variable "slot_type_ids" {
  type = map(string)
  description = "Slot type IDs for DiningSuggestionsIntent slots."
  default     = {}
}

