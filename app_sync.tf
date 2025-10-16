# resource "aws_appsync_graphql_api" "video_api" {
#   name                = "VideoStreamingAPI"
#   authentication_type = "AMAZON_COGNITO_USER_POOLS"

#   user_pool_config {
#     user_pool_id   = aws_cognito_user_pool.name.id
#     aws_region     = var.aws_region
#     default_action = "ALLOW"
#   }

#   schema = <<EOS
#     type Video {
#       id: ID!
#       title: String!
#       status: String!
#       url: String
#     }
#     type Query {
#       listVideos: [Video]!
#     }
#     type Mutation {
#       createVideo(title: String!): Video
#       generatePlaybackUrl(videoID: ID!): String
#     }
#     schema {
#       query: Query
#       mutation: Mutation
#     }
# EOS
# }

# # resource "aws_appsync_gra" "schema" {
# #   api_id = aws_appsync_graphql_api.video_api.id
# #   definition = <<EOS
# #     type Video {
# #       id: ID!
# #       title: String!
# #       status: String!
# #       url: String
# #     }
# #     type Query {
# #       listVideos: [Video]!
# #     }
# #     type Mutation {
# #       createVideo(title: String!): Video
# #       generatePlaybackUrl(videoID: ID!): String
# #     }
# #     schema {
# #       query: Query
# #       mutation: Mutation
# #     }
# # EOS
# # }

# # IAM roles
# resource "aws_iam_role" "appsync_dynamodb_role" {
#   name = "${var.project_name}-appsync-dynamodb-role"
#   assume_role_policy = jsonencode({
#     Version = "2012-10-17",
#     Statement = [{
#       Effect = "Allow",
#       Principal = { Service = "appsync.amazonaws.com" },
#       Action = "sts:AssumeRole"
#     }]
#   })
# }

# resource "aws_iam_role" "appsync_lambda_role" {
#   name = "${var.project_name}-appsync-lambda-role"
#   assume_role_policy = jsonencode({
#     Version = "2012-10-17",
#     Statement = [{
#       Effect = "Allow",
#       Principal = { Service = "appsync.amazonaws.com" },
#       Action = "sts:AssumeRole"
#     }]
#   })
# }

# # IAM policies
# resource "aws_iam_role_policy" "dynamodb_policy" {
#   name = "${var.project_name}-appsync-dynamodb-policy"
#   role = aws_iam_role.appsync_dynamodb_role.id
#   policy = jsonencode({
#     Version = "2012-10-17",
#     Statement = [{
#       Effect = "Allow",
#       Action = [
#         "dynamodb:Query",
#         "dynamodb:Scan",
#         "dynamodb:GetItem",
#         "dynamodb:PutItem",
#         "dynamodb:UpdateItem",
#         "dynamodb:DeleteItem"
#       ],
#       Resource = aws_dynamodb_table.videos.arn
#     }]
#   })
# }

# resource "aws_iam_role_policy" "appsync_lambda_policy" {
#   name = "${var.project_name}-appsync-lambda-policy"
#   role = aws_iam_role.appsync_lambda_role.id
#   policy = jsonencode({
#     Version = "2012-10-17",
#     Statement = [{
#       Effect = "Allow",
#       Action = ["lambda:InvokeFunction"],
#       Resource = [
#         aws_lambda_function.process_video.arn,
#         aws_lambda_function.update_status.arn
#       ]
#     }]
#   })
# }

# # Datasources
# resource "aws_appsync_datasource" "dynamodb_videos" {
#   api_id           = aws_appsync_graphql_api.video_api.id
#   name             = "VideosTableDS"
#   type             = "AMAZON_DYNAMODB"
#   service_role_arn = aws_iam_role.appsync_dynamodb_role.arn

#   dynamodb_config {
#     table_name = aws_dynamodb_table.videos.name
#   }
# }

# resource "aws_appsync_datasource" "lambda_functions" {
#   api_id           = aws_appsync_graphql_api.video_api.id
#   name             = "VideoLambdaDS"
#   type             = "AWS_LAMBDA"
#   service_role_arn = aws_iam_role.appsync_lambda_role.arn

#   lambda_config {
#     function_arn = aws_lambda_function.process_video.arn
#   }
# }

# # Resolvers
# resource "aws_appsync_resolver" "query_list_videos" {
#   api_id          = aws_appsync_graphql_api.video_api.id
#   type            = "Query"
#   field           = "listVideos"
#   data_source     = aws_appsync_datasource.dynamodb_videos.name
#   request_template  = <<EOT
#     { "version": "2018-05-29", "operation": "Scan", "limit": 50 }
# EOT
#   response_template = "$util.toJson($ctx.result.items)"
# }

# resource "aws_appsync_resolver" "create_video" {
#   api_id      = aws_appsync_graphql_api.video_api.id
#   type        = "Mutation"
#   field       = "createVideo"
#   data_source = aws_appsync_datasource.lambda_functions.name

#   request_template = <<REQ
# { "version":"2018-05-29", "operation":"Invoke", "payload": $util.toJson($context.arguments) }
# REQ
#   response_template = "$util.toJson($context.result)"
# }

# resource "aws_appsync_resolver" "generate_playback_url" {
#   api_id      = aws_appsync_graphql_api.video_api.id
#   type        = "Mutation"
#   field       = "generatePlaybackUrl"
#   data_source = aws_appsync_datasource.lambda_functions.name

#   request_template = <<REQ
# {
#   "version": "2018-05-29",
#   "operation": "Invoke",
#   "payload": { "type": "generateUrl", "videoId": "$ctx.args.videoID" }
# }
# REQ
#   response_template = "$util.toJson($ctx.result)"
# }


# --- AppSync Event API via CloudFormation ---
resource "aws_cloudformation_stack" "event_api" {
  name = "video-event-api"

  template_body = <<EOT
{
  "AWSTemplateFormatVersion": "2010-09-09",
  "Resources": {
    "VideoEventApi": {
      "Type": "AWS::AppSync::Api",
      "Properties": {
        "Name": "VideoEventAPI",
        "Protocol": "WEBSOCKETS",
        "AuthorizationType": "API_KEY"
      }
    },
    "DefaultNamespace": {
      "Type": "AWS::AppSync::ChannelNamespace",
      "Properties": {
        "ApiId": { "Ref": "VideoEventApi" },
        "Name": "default"
      }
    }
  },
  "Outputs": {
    "ApiId": {
      "Value": { "Ref": "VideoEventApi" }
    },
    "ApiArn": {
      "Value": { "Fn::GetAtt": ["VideoEventApi", "Arn"] }
    },
    "NamespaceName": {
      "Value": { "Ref": "DefaultNamespace" }
    }
  }
}
EOT
}
resource "aws_iam_role" "event_publisher_role" {
  name = "event-publisher-role"
  assume_role_policy = jsonencode({
    Version = "2012-10-17",
    Statement = [{
      Effect = "Allow",
      Principal = { Service = "lambda.amazonaws.com" },
      Action = "sts:AssumeRole"
    }]
  })
}

resource "aws_iam_role_policy" "event_publisher_policy" {
  role = aws_iam_role.event_publisher_role.id
  policy = jsonencode({
    Version = "2012-10-17",
    Statement = [{
      Effect   = "Allow",
      Action   = ["appsync:Publish"],
      Resource = [
        "${aws_cloudformation_stack.event_api.outputs["ApiArn"]}",
        "${aws_cloudformation_stack.event_api.outputs["ApiArn"]}/*"
      ]
    }]
  })
}
