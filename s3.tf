resource "aws_s3_bucket" "input" {
  bucket = "${var.bucket_prefix}-input-${random_id.random.hex}"
    force_destroy = true 
    tags = {
      Name = "InputBucketVideos"
    }
}

resource "aws_s3_bucket" "output" {
  bucket = "${var.bucket_prefix}-output-${random_id.random.hex}"
    force_destroy = true 
    tags = {
      Name = "OutputBucketVideos"
    }
}

resource "aws_s3_bucket_versioning" "input_versioning" {
  bucket = aws_s3_bucket.input.id
  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_versioning" "output_versioning" {
  bucket = aws_s3_bucket.output.id
  versioning_configuration {
    status = "Enabled"
  }
}


# Block public access in both buckets
resource "aws_s3_bucket_public_access_block" "input_pab" {
  bucket                  = aws_s3_bucket.input.id
  block_public_acls       = true
  ignore_public_acls      = true
  block_public_policy     = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_public_access_block" "output_pab" {
  bucket                  = aws_s3_bucket.output.id
  block_public_acls       = true
  ignore_public_acls      = true
  block_public_policy     = true
  restrict_public_buckets = true
}

resource "aws_cloudfront_origin_access_identity" "name" {
  comment = "OAI for S3 output bucket"
}

resource "aws_s3_bucket_policy" "policy" {
  bucket = aws_s3_bucket.output.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid       = "AllowCloudFrontServicePrincipalReadOnly"
        Effect    = "Allow"
        Principal = { Service = "cloudfront.amazonaws.com" }
        Action    = ["s3:GetObject"]
        Resource  = "${aws_s3_bucket.output.arn}/*"
        Condition = {
          StringEquals = {
            "AWS:SourceArn" = aws_cloudfront_distribution.distribution.arn
          }
        }
      }
    ]
  })
}

resource "aws_lambda_permission" "allow_s3_invoke" {
  statement_id  = "AllowS3Invoke"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.process_video.function_name
  principal     = "s3.amazonaws.com"
  source_arn    = aws_s3_bucket.input.arn
}


resource "aws_s3_bucket_notification" "name" {
  bucket = aws_s3_bucket.input.id
  lambda_function {
    lambda_function_arn = aws_lambda_function.process_video.arn
    events              = ["s3:ObjectCreated:*"]
    filter_prefix = "uploads/"
  }
    depends_on = [aws_lambda_permission.allow_s3_invoke]
}
