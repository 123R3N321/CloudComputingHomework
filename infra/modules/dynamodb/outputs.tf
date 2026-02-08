output "table_name" {
  value       = aws_dynamodb_table.restaurants.name
  description = "DynamoDB table name."
}

output "table_arn" {
  value       = aws_dynamodb_table.restaurants.arn
  description = "DynamoDB table ARN."
}
