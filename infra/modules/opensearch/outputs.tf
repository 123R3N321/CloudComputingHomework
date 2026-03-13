output "endpoint" {
  value       = aws_opensearch_domain.this.endpoint
  description = "OpenSearch domain endpoint."
}

output "arn" {
  value       = aws_opensearch_domain.this.arn
  description = "OpenSearch domain ARN."
}
