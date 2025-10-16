resource "aws_cloudwatch_event_rule" "mediaconvert_state_change" {
  name        = "${var.project_name}-mediaconvert-state-change"
  description = "React to MediaConvert job state changes"
  event_pattern = jsonencode({
    "source"      : ["aws.mediaconvert"],
    "detail-type" : ["MediaConvert Job State Change"],
    "detail" : {
      "status" : ["COMPLETE", "ERROR"]
    }
  })
}

resource "aws_cloudwatch_event_target" "mediaconvert_target_lambda" {
  rule      = aws_cloudwatch_event_rule.mediaconvert_state_change.name
  target_id = "UpdateStatusLambda"
  arn       = aws_lambda_function.update_status.arn
}

resource "aws_lambda_permission" "events_to_update_status" {
  statement_id  = "AllowEventBridgeInvoke"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.update_status.function_name
  principal     = "events.amazonaws.com"
  source_arn    = aws_cloudwatch_event_rule.mediaconvert_state_change.arn
}
