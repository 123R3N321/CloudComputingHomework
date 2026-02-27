resource "aws_s3_bucket" "website" {
  bucket = var.bucket_name
}

resource "aws_s3_account_public_access_block" "allow_public_policy" {
  count = var.allow_public_policy ? 1 : 0

  block_public_acls       = false
  block_public_policy     = false
  ignore_public_acls      = false
  restrict_public_buckets = false
}

resource "aws_s3_bucket_public_access_block" "website" {
  bucket                  = aws_s3_bucket.website.id
  block_public_acls       = false
  block_public_policy     = false
  ignore_public_acls      = false
  restrict_public_buckets = false
}

resource "aws_s3_bucket_website_configuration" "website" {
  bucket = aws_s3_bucket.website.id

  index_document {
    suffix = var.index_document
  }

  error_document {
    key = var.error_document
  }
}

resource "aws_s3_bucket_policy" "public_read" {
  bucket = aws_s3_bucket.website.id
  depends_on = [aws_s3_account_public_access_block.allow_public_policy]
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid       = "PublicReadGetObject"
        Effect    = "Allow"
        Principal = "*"
        Action    = "s3:GetObject"
        Resource  = "${aws_s3_bucket.website.arn}/*"
      }
    ]
  })
}

locals {
  content_types = {
    html  = "text/html"
    css   = "text/css"
    js    = "application/javascript"
    json  = "application/json"
    png   = "image/png"
    jpg   = "image/jpeg"
    jpeg  = "image/jpeg"
    gif   = "image/gif"
    svg   = "image/svg+xml"
    ico   = "image/x-icon"
    woff  = "font/woff"
    woff2 = "font/woff2"
    ttf   = "font/ttf"
    map   = "application/json"
  }

  upload_files = var.source_dir == null ? {} : {
    for file_path in fileset(var.source_dir, "**") : file_path => file_path
    if !startswith(file_path, ".git/")
      && !startswith(file_path, "swagger/")
      && file_path != ".gitignore"
      && file_path != "README.md"
      && file_path != "assets/js/config.js"
  }
}

resource "aws_s3_object" "frontend" {
  for_each = local.upload_files

  bucket = aws_s3_bucket.website.id
  key    = each.value
  source = "${var.source_dir}/${each.value}"
  etag   = filemd5("${var.source_dir}/${each.value}")

  content_type = lookup(
    local.content_types,
    lower(element(split(".", each.value), length(split(".", each.value)) - 1)),
    null
  )
}

resource "aws_s3_object" "config" {
  count = var.api_invoke_url == null ? 0 : 1

  bucket       = aws_s3_bucket.website.id
  key          = "assets/js/config.js"
  content      = "window.API_BASE_URL = \"${var.api_invoke_url}/v1\";"
  content_type = "application/javascript"
}
