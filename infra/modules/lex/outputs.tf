output "bot_id" {
  value       = aws_lexv2models_bot.bot.id
  description = "Lex bot ID."
}

output "bot_alias_id" {
  value       = aws_lexv2models_bot_alias.alias.bot_alias_id
  description = "Lex bot alias ID."
}

output "bot_alias_arn" {
  value       = aws_lexv2models_bot_alias.alias.bot_alias_arn
  description = "Lex bot alias ARN."
}
