# Terraform Infrastructure Notes

## User guide
1. Create and configure `infra/envs/dev.tfvars` with real values. Use `infra/envs/dev.tfvars.example` as reference
2. Apply core data: DynamoDB and SQS.
3. Apply Lambdas and API Gateway (Lambda zip packages are built locally).
4. Apply Lex bot and verify the bot alias is created.
5. Verify SES identity email.
6. Apply EventBridge scheduler to invoke LF2 every minute.
7. Terraform syncs `cloud-hw1-starter/` to the S3 website bucket and writes `assets/js/config.js` with the API URL.

## Cost controls
- Prefer `PAY_PER_REQUEST` for DynamoDB while developing.

## Inputs to review
- `swagger_template_path` should reference the provided swagger file.
- `ses_email_identity` must be verified in SES before LF2 can send emails.
- Lex alias is created manually (until provider adds support). Set `lex_bot_alias_id` in `dev.tfvars`.
 - Lex locale build requires slot priorities in `DiningSuggestionsIntent` (set in console for now).

## Data ingestion helpers
- `scripts/yelp_ingest.py` supports real Yelp API or mock data into DynamoDB.
