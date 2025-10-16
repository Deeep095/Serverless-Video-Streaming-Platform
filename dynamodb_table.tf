resource "aws_dynamodb_table" "videos" {
  name         = "${var.project_name}-videos"
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "VideoID"

  attribute {
    name = "VideoID"
    type = "S"
  }

  tags = {
    Project = var.project_name
  }
}
