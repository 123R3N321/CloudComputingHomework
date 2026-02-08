output "arn" {
  value       = aws_lambda_function.function.arn
  description = "Lambda ARN."
}

output "invoke_arn" {
  value       = aws_lambda_function.function.invoke_arn
  description = "Lambda invoke ARN."
}

output "function_name" {
  value       = aws_lambda_function.function.function_name
  description = "Lambda function name."
}

output "role_arn" {
  value       = aws_iam_role.lambda_role.arn
  description = "Lambda role ARN."
}
