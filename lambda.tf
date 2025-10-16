
data "archive_file" "process_video_zip" {
  type        = "zip"
  source_file = "lambda/process_video.py"
  output_path = "lambda/process_video.zip"
}
data "archive_file" "update_status_zip" {
  type        = "zip"
  source_file = "lambda/update_status.py"
  output_path = "lambda/update_status.zip"
}


# Lambda Execution Role
resource "aws_iam_role" "lambda_exec_role" {
  name = "${var.project_name}-lambda-exec-role"
  assume_role_policy = jsonencode({
    Version = "2012-10-17",
    Statement = [{
      Effect = "Allow",
      Principal = { Service = "lambda.amazonaws.com" },
      Action = "sts:AssumeRole"
    }]
  })
}
resource "aws_iam_role_policy_attachment" "lambda_basic_exec" {
  role       = aws_iam_role.lambda_exec_role.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole"
}




# Process video Lambda
resource "aws_lambda_function" "process_video" {
  function_name = "${var.project_name}-process-video"
  role          = aws_iam_role.mediaconvert_role.arn
  handler       = "app.handler"
  runtime       = "python3.10"
  filename      = data.archive_file.process_video_zip.output_path
  source_code_hash = data.archive_file.process_video_zip.output_base64sha256

  environment {
    variables = {
      AWS_REGION            = var.aws_region
      SECRET_NAME           = aws_secretsmanager_secret.newname.name
      MEDIACONVERT_ROLE     = aws_iam_role.mediaconvert_role.arn
      INPUT_BUCKET          = aws_s3_bucket.input.bucket
      OUTPUT_BUCKET         = aws_s3_bucket.output.bucket
      TABLE_NAME            = aws_dynamodb_table.videos.name
      CLOUDFRONT_DOMAIN     = aws_cloudfront_distribution.distribution.domain_name
      CLOUDFRONT_KEY_GROUP  = aws_cloudfront_key_group.key_group.id
    }
  }

  timeout = 60
  memory_size = 512
}



resource "aws_lambda_function" "update_status" {
  function_name = "${var.project_name}-update-status"
  role          = aws_iam_role.lambda_exec_role.arn
  handler       = "app.handler"
  runtime       = "python3.10"

  filename         = data.archive_file.update_status_zip.output_path
  source_code_hash = data.archive_file.process_video_zip.output_base64sha256

  environment {
    variables = {
      TABLE_NAME    = aws_dynamodb_table.videos.name
      OUTPUT_BUCKET = aws_s3_bucket.output.bucket
    }
  }

  timeout     = 60
  memory_size = 256
}

resource "aws_lambda_function" "notify_status" {
  function_name = "video-status-publisher"
  role          = aws_iam_role.event_publisher_role.arn
  handler       = "index.handler"
  runtime       = "python3.9"
  filename      = "lambda.zip"

  environment {
    variables = {
      EVENT_API_ID         = aws_cloudformation_stack.event_api.outputs["ApiId"]
      VIDEO_STATUS_CHANNEL = "/default/video-status"
    }
  }
}

