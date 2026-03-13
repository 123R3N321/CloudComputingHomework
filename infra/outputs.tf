output "frontend_website_url" {
  value       = module.s3_frontend.website_url
  description = "S3 website endpoint for the frontend."
}

output "api_invoke_url" {
  value       = module.api_gateway.invoke_url
  description = "API Gateway invoke URL."
}

output "lex_bot_id" {
  value       = module.lex.bot_id
  description = "Lex bot ID."
}

output "sqs_queue_url" {
  value       = module.sqs.queue_url
  description = "SQS queue URL."
}

output "dynamodb_table_name" {
  value       = module.dynamodb.table_name
  description = "DynamoDB table name."
}

output "opensearch_endpoint" {
  value       = module.opensearch.endpoint
  description = "OpenSearch domain endpoint."
}
