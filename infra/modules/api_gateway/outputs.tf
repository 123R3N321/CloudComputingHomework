output "invoke_url" {
  value       = aws_api_gateway_deployment.deployment.invoke_url
  description = "Invoke URL for the deployed stage."
}

output "execution_arn" {
  value       = aws_api_gateway_rest_api.api.execution_arn
  description = "Execution ARN for API Gateway."
}
