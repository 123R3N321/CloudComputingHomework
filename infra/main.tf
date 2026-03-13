module "s3_frontend" {
  source           = "./modules/s3_frontend"
  bucket_name      = var.frontend_bucket_name
  index_document   = var.frontend_index_document
  error_document   = var.frontend_error_document
  source_dir       = "${path.module}/../cloud-hw1-starter"
  api_invoke_url   = module.api_gateway.invoke_url
}

module "sqs" {
  source      = "./modules/sqs"
  queue_name  = var.sqs_queue_name
}

module "dynamodb" {
  source      = "./modules/dynamodb"
  table_name  = var.dynamodb_table_name
}

module "opensearch" {
  source                 = "./modules/opensearch"
  domain_name            = var.opensearch_domain_name
  engine_version         = var.opensearch_engine_version
  instance_type          = var.opensearch_instance_type
  instance_count         = var.opensearch_instance_count
  volume_size            = var.opensearch_volume_size
}

data "aws_iam_policy_document" "opensearch_access" {
  statement {
    effect = "Allow"
    actions = [
      "es:ESHttpGet",
      "es:ESHttpPost",
      "es:ESHttpPut",
      "es:ESHttpDelete"
    ]
    resources = ["${module.opensearch.arn}/*"]
    principals {
      type        = "AWS"
      identifiers = [
        "arn:aws:iam::${var.account_id}:root",
        module.lambda_lf2.role_arn
      ]
    }
  }
}

resource "aws_opensearch_domain_policy" "opensearch_access" {
  domain_name     = var.opensearch_domain_name
  access_policies = data.aws_iam_policy_document.opensearch_access.json
}

data "aws_iam_policy_document" "lf0_policy" {
  statement {
    effect = "Allow"
    actions = [
      "lex:RecognizeText",
      "lex:RecognizeUtterance"
    ]
    resources = ["*"]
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
    resources = ["${module.opensearch.arn}/*"]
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
      "ses:SendEmail",
      "ses:SendRawEmail"
    ]
    resources = ["*"]
  }
}

data "archive_file" "lf0" {
  type        = "zip"
  source_dir  = "${path.module}/../lambdas/lf0_chat"
  output_path = "${path.module}/.terraform/lf0.zip"
}

data "archive_file" "lf1" {
  type        = "zip"
  source_dir  = "${path.module}/../lambdas/lf1_lex_hook"
  output_path = "${path.module}/.terraform/lf1.zip"
}

data "archive_file" "lf2" {
  type        = "zip"
  source_dir  = "${path.module}/../lambdas/lf2_worker"
  output_path = "${path.module}/.terraform/lf2.zip"
}

module "lambda_lf0" {
  source            = "./modules/lambda"
  function_name     = "${var.project_name}-lf0-chat"
  handler           = "handler.lambda_handler"
  runtime           = var.lambda_runtime
  filename          = data.archive_file.lf0.output_path
  source_code_hash  = data.archive_file.lf0.output_base64sha256
  extra_policy_json = [data.aws_iam_policy_document.lf0_policy.json]
  environment_vars  = {
    LEX_BOT_ID       = module.lex.bot_id
    LEX_BOT_ALIAS_ID = var.lex_bot_alias_id
    LEX_LOCALE       = var.lex_locale
  }
}

module "lambda_lf1" {
  source            = "./modules/lambda"
  function_name     = "${var.project_name}-lf1-lex-hook"
  handler           = "handler.lambda_handler"
  runtime           = var.lambda_runtime
  filename          = data.archive_file.lf1.output_path
  source_code_hash  = data.archive_file.lf1.output_base64sha256
  extra_policy_json = [data.aws_iam_policy_document.lf1_policy.json]
  environment_vars  = {
    SQS_QUEUE_URL = module.sqs.queue_url
    DYNAMODB_TABLE_NAME = module.dynamodb.table_name
  }
}

module "lambda_lf2" {
  source            = "./modules/lambda"
  function_name     = "${var.project_name}-lf2-worker"
  handler           = "handler.lambda_handler"
  runtime           = var.lambda_runtime
  filename          = data.archive_file.lf2.output_path
  source_code_hash  = data.archive_file.lf2.output_base64sha256
  extra_policy_json = [data.aws_iam_policy_document.lf2_policy.json]
  environment_vars  = {
    SQS_QUEUE_URL         = module.sqs.queue_url
    DYNAMODB_TABLE_NAME   = module.dynamodb.table_name
    SES_EMAIL_IDENTITY    = var.ses_email_identity
    OPENSEARCH_ENDPOINT   = module.opensearch.endpoint
    OPENSEARCH_INDEX      = var.opensearch_index_name
  }
}

module "api_gateway" {
  source              = "./modules/api_gateway"
  name                = "${var.project_name}-api"
  stage_name          = var.api_stage_name
  region              = var.region
  swagger_template    = abspath("${path.module}/${var.swagger_template_path}")
  swagger_vars        = {
    lambda_invoke_arn = module.lambda_lf0.arn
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
}

resource "aws_lambda_permission" "lex_invoke_lf1" {
  statement_id  = "AllowLexInvoke"
  action        = "lambda:InvokeFunction"
  function_name = module.lambda_lf1.function_name
  principal     = "lexv2.amazonaws.com"
}

module "ses" {
  source            = "./modules/ses"
  email_identity    = var.ses_email_identity
}

module "scheduler" {
  source          = "./modules/scheduler"
  name            = "${var.project_name}-lf2-schedule"
  schedule        = var.scheduler_expression
  lambda_arn      = module.lambda_lf2.arn
}
