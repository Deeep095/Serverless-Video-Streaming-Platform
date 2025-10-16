resource "aws_cognito_user_pool" "name" {
  name = "VideoStreamingUserPool"
    auto_verified_attributes = ["email"]
    password_policy {
        minimum_length    = 8
        require_uppercase = true
        require_lowercase = true
        require_numbers   = true
    }
}

resource "aws_cognito_user_pool_client" "client" {
  name         = "VideoStreamingUserPoolClient"
  user_pool_id = aws_cognito_user_pool.name.id
    generate_secret = false
    explicit_auth_flows = [
      "ALLOW_USER_PASSWORD_AUTH",
      "ALLOW_REFRESH_TOKEN_AUTH",
      "ALLOW_USER_SRP_AUTH"
    ]
}

resource "aws_cognito_user_group" "name" {
  name = "VideoStreamingUserGroup"
    user_pool_id = aws_cognito_user_pool.name.id
    description = "group for admin users with upload permissions"
}

# Normal Users - viewers only
resource "aws_cognito_user_group" "users" {
  user_pool_id = aws_cognito_user_pool.name.id
  name         = "users"
  description  = "viewer"
}



