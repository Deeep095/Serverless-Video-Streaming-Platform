output "cloudfront_domain" {
  value = aws_cloudfront_distribution.distribution.domain_name
}

output "cognito_user_pool_id" {
  value = aws_cognito_user_pool.name.id
}

output "cognito_client_id" {
  value = aws_cognito_user_pool_client.client.id
}

output "dynamodb_table" {
  value = aws_dynamodb_table.videos.name
}

output "cf_key_pair_id" {
  value = aws_cloudfront_public_key.public_key.id
}