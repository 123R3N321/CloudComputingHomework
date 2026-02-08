module "s3_frontend" {
  source           = "./modules/s3_frontend"
  bucket_name      = var.frontend_bucket_name
  index_document   = var.frontend_index_document
  error_document   = var.frontend_error_document
}

module "sqs" {
  source      = "./modules/sqs"
  queue_name  = var.sqs_queue_name
}

module "dynamodb" {
  source      = "./modules/dynamodb"
  table_name  = var.dynamodb_table_name
}

data "aws_iam_policy_document" "lf0_policy" {
  statement {
    effect = "Allow"
    actions = [
      "lex:RecognizeText",
      "lex:RecognizeUtterance"
    ]
    resources = [module.lex.bot_alias_arn]
  }
}

data "aws_iam_policy_document" "lf1_policy" {
  statement {
    effect = "Allow"
    actions = [
      "sqs:SendMessage"
    ]
    resources = [module.sqs.queue_arn]
  }
}

data "aws_iam_policy_document" "lf2_policy" {
  statement {
    effect = "Allow"
    actions = [
      "sqs:ReceiveMessage",
      "sqs:DeleteMessage",
      "sqs:GetQueueAttributes",
      "sqs:ChangeMessageVisibility"
    ]
    resources = [module.sqs.queue_arn]
  }

  statement {
    effect = "Allow"
    actions = [
      "dynamodb:GetItem",
      "dynamodb:Query",
      "dynamodb:Scan"
    ]
    resources = [module.dynamodb.table_arn]
  }

  statement {
    effect = "Allow"
    actions = [
      "es:ESHttpGet",
      "es:ESHttpPost"
    ]
    resources = ["${module.opensearch.domain_arn}/*"]
  }

  statement {
    effect = "Allow"
    actions = [
      "ses:SendEmail",
      "ses:SendRawEmail"
    ]
    resources = ["*"]
  }
}

module "lambda_lf0" {
  source            = "./modules/lambda"
  function_name     = "${var.project_name}-lf0-chat"
  handler           = "handler.lambda_handler"
  runtime           = var.lambda_runtime
  s3_bucket         = var.lambda_artifact_bucket
  s3_key            = var.lambda_artifact_keys["lf0"]
  extra_policy_json = [data.aws_iam_policy_document.lf0_policy.json]
  environment_vars  = {
    LEX_BOT_ID       = module.lex.bot_id
    LEX_BOT_ALIAS_ID = module.lex.bot_alias_id
    LEX_LOCALE       = var.lex_locale
  }
}

module "lambda_lf1" {
  source            = "./modules/lambda"
  function_name     = "${var.project_name}-lf1-lex-hook"
  handler           = "handler.lambda_handler"
  runtime           = var.lambda_runtime
  s3_bucket         = var.lambda_artifact_bucket
  s3_key            = var.lambda_artifact_keys["lf1"]
  extra_policy_json = [data.aws_iam_policy_document.lf1_policy.json]
  environment_vars  = {
    SQS_QUEUE_URL = module.sqs.queue_url
  }
}

module "lambda_lf2" {
  source            = "./modules/lambda"
  function_name     = "${var.project_name}-lf2-worker"
  handler           = "handler.lambda_handler"
  runtime           = var.lambda_runtime
  s3_bucket         = var.lambda_artifact_bucket
  s3_key            = var.lambda_artifact_keys["lf2"]
  extra_policy_json = [data.aws_iam_policy_document.lf2_policy.json]
  environment_vars  = {
    SQS_QUEUE_URL         = module.sqs.queue_url
    DYNAMODB_TABLE_NAME   = module.dynamodb.table_name
    OPENSEARCH_ENDPOINT   = module.opensearch.endpoint
    SES_EMAIL_IDENTITY    = var.ses_email_identity
  }
}

module "api_gateway" {
  source              = "./modules/api_gateway"
  name                = "${var.project_name}-api"
  stage_name          = var.api_stage_name
  swagger_template    = var.swagger_template_path
  swagger_vars        = {
    lambda_invoke_arn = module.lambda_lf0.invoke_arn
    region            = var.region
  }
}

resource "aws_lambda_permission" "api_invoke_lf0" {
  statement_id  = "AllowApiGatewayInvoke"
  action        = "lambda:InvokeFunction"
  function_name = module.lambda_lf0.function_name
  principal     = "apigateway.amazonaws.com"
  source_arn    = "${module.api_gateway.execution_arn}/*/*"
}

module "lex" {
  source              = "./modules/lex"
  bot_name            = var.lex_bot_name
  locale              = var.lex_locale
  child_directed      = var.lex_child_directed
  lambda_hook_arn     = module.lambda_lf1.arn
  slot_type_ids       = var.lex_slot_type_ids
}

resource "aws_lambda_permission" "lex_invoke_lf1" {
  statement_id  = "AllowLexInvoke"
  action        = "lambda:InvokeFunction"
  function_name = module.lambda_lf1.function_name
  principal     = "lexv2.amazonaws.com"
  source_arn    = module.lex.bot_alias_arn
}

module "ses" {
  source            = "./modules/ses"
  email_identity    = var.ses_email_identity
}

module "opensearch" {
  source                = "./modules/opensearch"
  domain_name           = var.opensearch_domain_name
  engine_version        = var.opensearch_engine_version
  instance_type         = var.opensearch_instance_type
  volume_size           = var.opensearch_volume_size
  master_user_name      = var.opensearch_master_user_name
  master_user_password  = var.opensearch_master_user_password
  account_id            = var.account_id
}

module "scheduler" {
  source          = "./modules/scheduler"
  name            = "${var.project_name}-lf2-schedule"
  schedule        = var.scheduler_expression
  lambda_arn      = module.lambda_lf2.arn
}
