resource "aws_dynamodb_table" "restaurants" {
  name         = var.table_name
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "business_id"

  attribute {
    name = "business_id"
    type = "S"
  }

}
