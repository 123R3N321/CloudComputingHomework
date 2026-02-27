locals {
  swagger_body = templatefile(var.swagger_template, var.swagger_vars)
}

resource "aws_api_gateway_rest_api" "api" {
  name = var.name
  body = local.swagger_body
}

resource "aws_api_gateway_deployment" "deployment" {
  rest_api_id = aws_api_gateway_rest_api.api.id

  triggers = {
    redeploy = sha1(local.swagger_body)
  }
}

resource "aws_api_gateway_stage" "stage" {
  rest_api_id   = aws_api_gateway_rest_api.api.id
  deployment_id = aws_api_gateway_deployment.deployment.id
  stage_name    = var.stage_name
}
