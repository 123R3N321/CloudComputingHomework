output "endpoint" {
  value       = aws_opensearch_domain.domain.endpoint
  description = "OpenSearch domain endpoint."
}

output "domain_arn" {
  value       = aws_opensearch_domain.domain.arn
  description = "OpenSearch domain ARN."
}
