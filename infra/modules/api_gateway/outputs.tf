output "invoke_url" {
  value       = "https://${aws_api_gateway_rest_api.api.id}.execute-api.${var.region}.amazonaws.com/${aws_api_gateway_stage.stage.stage_name}"
  description = "Invoke URL for the deployed stage."
}

output "execution_arn" {
  value       = aws_api_gateway_rest_api.api.execution_arn
  description = "Execution ARN for API Gateway."
}
