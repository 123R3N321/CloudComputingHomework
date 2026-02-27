data "aws_iam_policy_document" "assume_role" {
  statement {
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["lambda.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "lambda_role" {
  name               = "${var.function_name}-role"
  assume_role_policy = data.aws_iam_policy_document.assume_role.json
}

resource "aws_iam_role_policy" "basic_logs" {
  name = "${var.function_name}-logs"
  role = aws_iam_role.lambda_role.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "logs:CreateLogGroup",
          "logs:CreateLogStream",
          "logs:PutLogEvents"
        ]
        Resource = "*"
      }
    ]
  })
}

resource "aws_iam_role_policy" "extra" {
  count  = length(var.extra_policy_json)
  name   = "${var.function_name}-extra-${count.index}"
  role   = aws_iam_role.lambda_role.id
  policy = var.extra_policy_json[count.index]
}

resource "aws_lambda_function" "function" {
  function_name = var.function_name
  handler       = var.handler
  runtime       = var.runtime
  role          = aws_iam_role.lambda_role.arn
  s3_bucket     = var.s3_bucket
  s3_key        = var.s3_key
  s3_object_version = var.s3_object_version
  filename      = var.filename
  source_code_hash = var.source_code_hash
  timeout       = var.timeout
  memory_size   = var.memory_size

  environment {
    variables = var.environment_vars
  }
}
