output "queue_url" {
  value       = aws_sqs_queue.queue.url
  description = "SQS queue URL."
}

output "queue_arn" {
  value       = aws_sqs_queue.queue.arn
  description = "SQS queue ARN."
}
