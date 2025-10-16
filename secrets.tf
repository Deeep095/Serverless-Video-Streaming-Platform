
resource "aws_secretsmanager_secret" "newname" {
  name        = "${var.project_name}/cloudfront/keypair"
  description = "CloudFront keypair private key and metadata for signing URLs"
  tags        = { Project = var.project_name }
  recovery_window_in_days = 0
  # lifecycle {
  #   prevent_destroy = true
  # }
}

# Store the key pair ID and private key as a JSON object
resource "aws_secretsmanager_secret_version" "cf_signing_version" {
  secret_id     = aws_secretsmanager_secret.newname.id
  secret_string = jsonencode({
    CloudFrontKeyId      = aws_cloudfront_public_key.public_key.id
    CloudFrontPrivateKey = trimspace(file("${path.module}/cloudfront-private.pem"))
  })
}
