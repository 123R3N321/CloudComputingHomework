# Terraform Infrastructure Notes

## Deployment order (recommended)
1. Configure `infra/envs/dev.tfvars` with real values.
2. Create the artifact bucket and upload Lambda zips.
3. Apply core data: DynamoDB and SQS.
4. Apply Lambdas and API Gateway.
5. Apply Lex bot and verify the bot alias is created.
6. Verify SES identity email.
7. Apply OpenSearch domain last to minimize costs.
8. Apply EventBridge scheduler to invoke LF2 every minute.
9. Deploy frontend build to the S3 website bucket.

## Cost controls
- Keep OpenSearch minimal: 1 data node, `t3.small.search`, 1 AZ, no standby.
- Destroy the OpenSearch domain as soon as you finish testing.
- Prefer `PAY_PER_REQUEST` for DynamoDB while developing.

## Inputs to review
- `swagger_template_path` should reference the provided swagger file.
- `lex_slot_type_ids` must be populated with slot type IDs for Lex.
- `ses_email_identity` must be verified in SES before LF2 can send emails.
