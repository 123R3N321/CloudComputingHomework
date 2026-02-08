output "email_identity" {
  value       = aws_ses_email_identity.identity.email
  description = "Verified SES email identity."
}
