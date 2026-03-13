## Cloud Computing Homework (Dining Concierge)

This repo provisions a serverless dining concierge app on AWS using Terraform and
includes the frontend, chatbot API, and data pipeline.

### Prereqs
- Terraform
- Python 3.10+
- AWS CLI credentials configured for your account
- An SES-verified sender email (SES sandbox is fine)
- Yelp API key (check status at [Yelp Developers](https://www.yelp.com/developers/v3/manage_app?utm_source=web&utm_medium=starter-tier&utm_campaign=signup))

### Configure
1. Copy `infra/envs/dev.tfvars.example` to `infra/envs/dev.tfvars` and fill in:
   - `account_id`, `frontend_bucket_name`, `ses_email_identity`
   - Optional: OpenSearch settings and other defaults
2. Set your Yelp API key when ingesting data:
   - `export YELP_API_KEY=...`

### Deploy Infra
```
terraform -chdir=infra init
terraform -chdir=infra apply -var-file=envs/dev.tfvars
```

### Manual Console Steps (Required)
Lex bot (Amazon Lex V2):
1. Open the Lex console and find the bot created by Terraform (`lex_bot_name`).
2. Build the locale (en_US).
3. Create a bot alias (e.g., `prod`) and note the alias ID.
4. Update `lex_bot_alias_id` in `infra/envs/dev.tfvars`.
5. Re-apply Terraform to update the LF0 env var:
```
terraform -chdir=infra apply -var-file=envs/dev.tfvars
```

SES (Simple Email Service):
1. Verify the `ses_email_identity` email in the SES console.
2. If in sandbox, only verified recipients will receive mail.

### Data Ingestion
Populate DynamoDB with Yelp data:
```
export DYNAMODB_TABLE_NAME=yelp-restaurants
export YELP_LOCATION=Manhattan
export CUISINES="Chinese,Italian,Japanese,Mexican,Thai"
python scripts/yelp_ingest.py --clear
```

Index data into OpenSearch:
```
export OPENSEARCH_ENDPOINT=<domain-endpoint>
export OPENSEARCH_INDEX=restaurants
export DYNAMODB_TABLE_NAME=yelp-restaurants
python scripts/opensearch_index.py
```

### Frontend
The frontend is uploaded to S3 by Terraform from `cloud-hw1-starter/`. The API
base URL is injected into `assets/js/config.js` automatically.

### Destroy Infra (Cost Control)
This removes all Terraform-managed resources, including OpenSearch:
```
scripts/destroy_infra.sh
```
