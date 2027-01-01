# The match expression covers only the pattern features this rule uses
# ($or, exact values and `prefix`): it is not a general EventBridge matcher.

mock_provider "aws" {
  mock_data "aws_iam_policy_document" {
    defaults = {
      json = "{\"Version\":\"2012-10-17\",\"Statement\":[]}"
    }
  }

  mock_resource "aws_sns_topic" {
    defaults = {
      arn = "arn:aws:sns:eu-west-2:111122223333:security-alerts"
    }
  }

  mock_resource "aws_kms_key" {
    defaults = {
      arn = "arn:aws:kms:eu-west-2:111122223333:key/00000000-0000-0000-0000-000000000000"
    }
  }
}

variables {
  account_id   = "111122223333"
  alerts_email = "alerts@example.com"
}

# Applied, not planned: the pattern holds the topic's ARN.
run "alerts" {
  module {
    source = "./modules/alerts"
  }

  assert {
    condition = alltrue([for r in [
      aws_cloudwatch_event_rule.guardduty[0],
      aws_cloudwatch_event_rule.securityhub[0],
      aws_cloudwatch_event_rule.root_login[0],
      aws_cloudwatch_event_rule.tampering[0],
    ] : r.state == "ENABLED"])
    error_message = "Every rule must set state, or a disabled one is hidden from the plan."
  }

  assert {
    condition     = length(aws_cloudwatch_event_rule.tampering[0].event_pattern) <= 2048
    error_message = "EventBridge refuses patterns over 2048 characters."
  }

  assert {
    condition = length([
      for e in jsondecode(file("tests/events/tampering.json")).match : e.detail.eventName
      if !(contains(jsondecode(aws_cloudwatch_event_rule.tampering[0].event_pattern)["detail-type"], e["detail-type"]) && anytrue([
        for b in jsondecode(aws_cloudwatch_event_rule.tampering[0].event_pattern).detail["$or"] :
        contains(b.eventSource, e.detail.eventSource)
        && contains(b.eventName, e.detail.eventName)
        && alltrue([
          for k, values in try(b.requestParameters, {}) : anytrue([
            for v in values : try(startswith(e.detail.requestParameters[k], v.prefix), v == e.detail.requestParameters[k], false)
          ])
        ])
      ]))
    ]) == 0
    error_message = "Every event under `match` in tampering.json must match."
  }

  assert {
    condition = length([
      for e in jsondecode(file("tests/events/tampering.json")).ignore : e.detail.eventName
      if(contains(jsondecode(aws_cloudwatch_event_rule.tampering[0].event_pattern)["detail-type"], e["detail-type"]) && anytrue([
        for b in jsondecode(aws_cloudwatch_event_rule.tampering[0].event_pattern).detail["$or"] :
        contains(b.eventSource, e.detail.eventSource)
        && contains(b.eventName, e.detail.eventName)
        && alltrue([
          for k, values in try(b.requestParameters, {}) : anytrue([
            for v in values : try(startswith(e.detail.requestParameters[k], v.prefix), v == e.detail.requestParameters[k], false)
          ])
        ])
      ]))
    ]) == 0
    error_message = "No event under `ignore` in tampering.json may match."
  }
}
