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

run "cloudwatch_alarms_can_publish" {
  module {
    source = "./modules/alerts"
  }

  assert {
    condition = length([
      for s in data.aws_iam_policy_document.topic.statement : s
      if contains(flatten([for p in s.principals : tolist(p.identifiers)]), "cloudwatch.amazonaws.com") && contains(s.actions, "sns:Publish")
    ]) == 1
    error_message = "The topic must let CloudWatch publish."
  }

  assert {
    condition = length([
      for s in data.aws_iam_policy_document.sns_kms.statement : s
      if contains(flatten([for p in s.principals : tolist(p.identifiers)]), "cloudwatch.amazonaws.com") && alltrue([for a in ["kms:GenerateDataKey*", "kms:Decrypt"] : contains(s.actions, a)])
    ]) == 1
    error_message = "The topic is encrypted, so CloudWatch needs its key too."
  }

  assert {
    condition = alltrue([
      for s in concat(data.aws_iam_policy_document.topic.statement, data.aws_iam_policy_document.sns_kms.statement) :
      anytrue([for c in s.condition : c.test == "StringEquals" && c.variable == "aws:SourceAccount" && tolist(c.values) == tolist(["111122223333"])])
      if anytrue([for p in s.principals : p.type == "Service"])
    ])
    error_message = "Every AWS service must be limited to this account."
  }
}
