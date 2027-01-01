# Each rendered pattern against sample events shaped on AWS's documented ones
# (tests/events). The match expression covers only the pattern features these
# rules use: it is not a general EventBridge matcher.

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

run "root_api" {
  command = plan

  module {
    source = "./modules/alerts"
  }

  assert {
    condition = (
      contains(lookup(jsondecode(aws_cloudwatch_event_rule.root_api[0].event_pattern), "source", [jsondecode(file("tests/events/root-create-user.json")).source]), jsondecode(file("tests/events/root-create-user.json")).source)
      && contains(try(jsondecode(aws_cloudwatch_event_rule.root_api[0].event_pattern)["detail-type"], [jsondecode(file("tests/events/root-create-user.json"))["detail-type"]]), jsondecode(file("tests/events/root-create-user.json"))["detail-type"])
      && contains(jsondecode(aws_cloudwatch_event_rule.root_api[0].event_pattern).detail.userIdentity.type, jsondecode(file("tests/events/root-create-user.json")).detail.userIdentity.type)
      && (try(jsondecode(aws_cloudwatch_event_rule.root_api[0].event_pattern).detail.userIdentity.invokedBy[0].exists, true) || !can(jsondecode(file("tests/events/root-create-user.json")).detail.userIdentity.invokedBy))
      && !contains(keys(jsondecode(aws_cloudwatch_event_rule.root_api[0].event_pattern).detail), "eventName")
    )
    error_message = "root-create-user must match."
  }

  assert {
    condition = (
      contains(lookup(jsondecode(aws_cloudwatch_event_rule.root_api[0].event_pattern), "source", [jsondecode(file("tests/events/root-delete-bucket.json")).source]), jsondecode(file("tests/events/root-delete-bucket.json")).source)
      && contains(try(jsondecode(aws_cloudwatch_event_rule.root_api[0].event_pattern)["detail-type"], [jsondecode(file("tests/events/root-delete-bucket.json"))["detail-type"]]), jsondecode(file("tests/events/root-delete-bucket.json"))["detail-type"])
      && contains(jsondecode(aws_cloudwatch_event_rule.root_api[0].event_pattern).detail.userIdentity.type, jsondecode(file("tests/events/root-delete-bucket.json")).detail.userIdentity.type)
      && (try(jsondecode(aws_cloudwatch_event_rule.root_api[0].event_pattern).detail.userIdentity.invokedBy[0].exists, true) || !can(jsondecode(file("tests/events/root-delete-bucket.json")).detail.userIdentity.invokedBy))
      && !contains(keys(jsondecode(aws_cloudwatch_event_rule.root_api[0].event_pattern).detail), "eventName")
    )
    error_message = "root-delete-bucket must match."
  }

  assert {
    condition = (
      contains(lookup(jsondecode(aws_cloudwatch_event_rule.root_api[0].event_pattern), "source", [jsondecode(file("tests/events/root-list-buckets.json")).source]), jsondecode(file("tests/events/root-list-buckets.json")).source)
      && contains(try(jsondecode(aws_cloudwatch_event_rule.root_api[0].event_pattern)["detail-type"], [jsondecode(file("tests/events/root-list-buckets.json"))["detail-type"]]), jsondecode(file("tests/events/root-list-buckets.json"))["detail-type"])
      && contains(jsondecode(aws_cloudwatch_event_rule.root_api[0].event_pattern).detail.userIdentity.type, jsondecode(file("tests/events/root-list-buckets.json")).detail.userIdentity.type)
      && (try(jsondecode(aws_cloudwatch_event_rule.root_api[0].event_pattern).detail.userIdentity.invokedBy[0].exists, true) || !can(jsondecode(file("tests/events/root-list-buckets.json")).detail.userIdentity.invokedBy))
      && !contains(keys(jsondecode(aws_cloudwatch_event_rule.root_api[0].event_pattern).detail), "eventName")
    )
    error_message = "root-list-buckets must match."
  }

  assert {
    condition = !(
      contains(lookup(jsondecode(aws_cloudwatch_event_rule.root_api[0].event_pattern), "source", [jsondecode(file("tests/events/user-console-login.json")).source]), jsondecode(file("tests/events/user-console-login.json")).source)
      && contains(try(jsondecode(aws_cloudwatch_event_rule.root_api[0].event_pattern)["detail-type"], [jsondecode(file("tests/events/user-console-login.json"))["detail-type"]]), jsondecode(file("tests/events/user-console-login.json"))["detail-type"])
      && contains(jsondecode(aws_cloudwatch_event_rule.root_api[0].event_pattern).detail.userIdentity.type, jsondecode(file("tests/events/user-console-login.json")).detail.userIdentity.type)
      && (try(jsondecode(aws_cloudwatch_event_rule.root_api[0].event_pattern).detail.userIdentity.invokedBy[0].exists, true) || !can(jsondecode(file("tests/events/user-console-login.json")).detail.userIdentity.invokedBy))
      && !contains(keys(jsondecode(aws_cloudwatch_event_rule.root_api[0].event_pattern).detail), "eventName")
    )
    error_message = "user-console-login must not match."
  }

  assert {
    condition = !(
      contains(lookup(jsondecode(aws_cloudwatch_event_rule.root_api[0].event_pattern), "source", [jsondecode(file("tests/events/root-console-login.json")).source]), jsondecode(file("tests/events/root-console-login.json")).source)
      && contains(try(jsondecode(aws_cloudwatch_event_rule.root_api[0].event_pattern)["detail-type"], [jsondecode(file("tests/events/root-console-login.json"))["detail-type"]]), jsondecode(file("tests/events/root-console-login.json"))["detail-type"])
      && contains(jsondecode(aws_cloudwatch_event_rule.root_api[0].event_pattern).detail.userIdentity.type, jsondecode(file("tests/events/root-console-login.json")).detail.userIdentity.type)
      && (try(jsondecode(aws_cloudwatch_event_rule.root_api[0].event_pattern).detail.userIdentity.invokedBy[0].exists, true) || !can(jsondecode(file("tests/events/root-console-login.json")).detail.userIdentity.invokedBy))
      && !contains(keys(jsondecode(aws_cloudwatch_event_rule.root_api[0].event_pattern).detail), "eventName")
    )
    error_message = "root-console-login must not match."
  }

  assert {
    condition = !(
      contains(lookup(jsondecode(aws_cloudwatch_event_rule.root_api[0].event_pattern), "source", [jsondecode(file("tests/events/user-create-user.json")).source]), jsondecode(file("tests/events/user-create-user.json")).source)
      && contains(try(jsondecode(aws_cloudwatch_event_rule.root_api[0].event_pattern)["detail-type"], [jsondecode(file("tests/events/user-create-user.json"))["detail-type"]]), jsondecode(file("tests/events/user-create-user.json"))["detail-type"])
      && contains(jsondecode(aws_cloudwatch_event_rule.root_api[0].event_pattern).detail.userIdentity.type, jsondecode(file("tests/events/user-create-user.json")).detail.userIdentity.type)
      && (try(jsondecode(aws_cloudwatch_event_rule.root_api[0].event_pattern).detail.userIdentity.invokedBy[0].exists, true) || !can(jsondecode(file("tests/events/user-create-user.json")).detail.userIdentity.invokedBy))
      && !contains(keys(jsondecode(aws_cloudwatch_event_rule.root_api[0].event_pattern).detail), "eventName")
    )
    error_message = "user-create-user must not match."
  }

  assert {
    condition = !(
      contains(lookup(jsondecode(aws_cloudwatch_event_rule.root_api[0].event_pattern), "source", [jsondecode(file("tests/events/service-on-behalf-of-root.json")).source]), jsondecode(file("tests/events/service-on-behalf-of-root.json")).source)
      && contains(try(jsondecode(aws_cloudwatch_event_rule.root_api[0].event_pattern)["detail-type"], [jsondecode(file("tests/events/service-on-behalf-of-root.json"))["detail-type"]]), jsondecode(file("tests/events/service-on-behalf-of-root.json"))["detail-type"])
      && contains(jsondecode(aws_cloudwatch_event_rule.root_api[0].event_pattern).detail.userIdentity.type, jsondecode(file("tests/events/service-on-behalf-of-root.json")).detail.userIdentity.type)
      && (try(jsondecode(aws_cloudwatch_event_rule.root_api[0].event_pattern).detail.userIdentity.invokedBy[0].exists, true) || !can(jsondecode(file("tests/events/service-on-behalf-of-root.json")).detail.userIdentity.invokedBy))
      && !contains(keys(jsondecode(aws_cloudwatch_event_rule.root_api[0].event_pattern).detail), "eventName")
    )
    error_message = "service-on-behalf-of-root must not match."
  }

  assert {
    condition     = aws_cloudwatch_event_rule.root_api[0].state == "ENABLED_WITH_ALL_CLOUDTRAIL_MANAGEMENT_EVENTS"
    error_message = "Read-only calls are only matched in this state."
  }
}

run "root_login" {
  command = plan

  module {
    source = "./modules/alerts"
  }

  assert {
    condition = (
      contains(lookup(jsondecode(aws_cloudwatch_event_rule.root_login[0].event_pattern), "source", [jsondecode(file("tests/events/root-console-login.json")).source]), jsondecode(file("tests/events/root-console-login.json")).source)
      && contains(try(jsondecode(aws_cloudwatch_event_rule.root_login[0].event_pattern)["detail-type"], [jsondecode(file("tests/events/root-console-login.json"))["detail-type"]]), jsondecode(file("tests/events/root-console-login.json"))["detail-type"])
      && contains(jsondecode(aws_cloudwatch_event_rule.root_login[0].event_pattern).detail.userIdentity.type, jsondecode(file("tests/events/root-console-login.json")).detail.userIdentity.type)
      && (try(jsondecode(aws_cloudwatch_event_rule.root_login[0].event_pattern).detail.userIdentity.invokedBy[0].exists, true) || !can(jsondecode(file("tests/events/root-console-login.json")).detail.userIdentity.invokedBy))
      && !contains(keys(jsondecode(aws_cloudwatch_event_rule.root_login[0].event_pattern).detail), "eventName")
    )
    error_message = "root-console-login must match."
  }

  assert {
    condition = !(
      contains(lookup(jsondecode(aws_cloudwatch_event_rule.root_login[0].event_pattern), "source", [jsondecode(file("tests/events/user-console-login.json")).source]), jsondecode(file("tests/events/user-console-login.json")).source)
      && contains(try(jsondecode(aws_cloudwatch_event_rule.root_login[0].event_pattern)["detail-type"], [jsondecode(file("tests/events/user-console-login.json"))["detail-type"]]), jsondecode(file("tests/events/user-console-login.json"))["detail-type"])
      && contains(jsondecode(aws_cloudwatch_event_rule.root_login[0].event_pattern).detail.userIdentity.type, jsondecode(file("tests/events/user-console-login.json")).detail.userIdentity.type)
      && (try(jsondecode(aws_cloudwatch_event_rule.root_login[0].event_pattern).detail.userIdentity.invokedBy[0].exists, true) || !can(jsondecode(file("tests/events/user-console-login.json")).detail.userIdentity.invokedBy))
      && !contains(keys(jsondecode(aws_cloudwatch_event_rule.root_login[0].event_pattern).detail), "eventName")
    )
    error_message = "user-console-login must not match."
  }

  assert {
    condition = !(
      contains(lookup(jsondecode(aws_cloudwatch_event_rule.root_login[0].event_pattern), "source", [jsondecode(file("tests/events/root-create-user.json")).source]), jsondecode(file("tests/events/root-create-user.json")).source)
      && contains(try(jsondecode(aws_cloudwatch_event_rule.root_login[0].event_pattern)["detail-type"], [jsondecode(file("tests/events/root-create-user.json"))["detail-type"]]), jsondecode(file("tests/events/root-create-user.json"))["detail-type"])
      && contains(jsondecode(aws_cloudwatch_event_rule.root_login[0].event_pattern).detail.userIdentity.type, jsondecode(file("tests/events/root-create-user.json")).detail.userIdentity.type)
      && (try(jsondecode(aws_cloudwatch_event_rule.root_login[0].event_pattern).detail.userIdentity.invokedBy[0].exists, true) || !can(jsondecode(file("tests/events/root-create-user.json")).detail.userIdentity.invokedBy))
      && !contains(keys(jsondecode(aws_cloudwatch_event_rule.root_login[0].event_pattern).detail), "eventName")
    )
    error_message = "root-create-user must not match."
  }
}
