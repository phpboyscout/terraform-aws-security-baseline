# Each rendered pattern against sample events shaped on AWS's documented ones
# (tests/events). The match expression covers only the pattern features these
# rules use: it is not a general EventBridge matcher.

mock_provider "aws" {
  mock_data "aws_iam_policy_document" {
    defaults = {
      json = "{\"Version\":\"2012-10-17\",\"Statement\":[]}"
    }
  }
  mock_data "aws_region" {
    defaults = {
      region = "us-east-1"
    }
  }
  mock_resource "aws_iam_role" {
    defaults = {
      arn = "arn:aws:iam::111122223333:role/root-activity-forward-us-east-1"
    }
  }
}

variables {
  event_bus_arn = "arn:aws:events:eu-west-2:111122223333:event-bus/default"
}

run "forwards_root_activity" {
  command = plan

  module {
    source = "./modules/root-forwarder"
  }

  assert {
    condition = (
      contains(lookup(jsondecode(aws_cloudwatch_event_rule.root.event_pattern), "source", [jsondecode(file("tests/events/root-console-login.json")).source]), jsondecode(file("tests/events/root-console-login.json")).source)
      && contains(try(jsondecode(aws_cloudwatch_event_rule.root.event_pattern)["detail-type"], [jsondecode(file("tests/events/root-console-login.json"))["detail-type"]]), jsondecode(file("tests/events/root-console-login.json"))["detail-type"])
      && contains(jsondecode(aws_cloudwatch_event_rule.root.event_pattern).detail.userIdentity.type, jsondecode(file("tests/events/root-console-login.json")).detail.userIdentity.type)
      && (try(jsondecode(aws_cloudwatch_event_rule.root.event_pattern).detail.userIdentity.invokedBy[0].exists, true) || !can(jsondecode(file("tests/events/root-console-login.json")).detail.userIdentity.invokedBy))
      && !contains(keys(jsondecode(aws_cloudwatch_event_rule.root.event_pattern).detail), "eventName")
    )
    error_message = "root-console-login must match."
  }

  assert {
    condition = (
      contains(lookup(jsondecode(aws_cloudwatch_event_rule.root.event_pattern), "source", [jsondecode(file("tests/events/root-create-user.json")).source]), jsondecode(file("tests/events/root-create-user.json")).source)
      && contains(try(jsondecode(aws_cloudwatch_event_rule.root.event_pattern)["detail-type"], [jsondecode(file("tests/events/root-create-user.json"))["detail-type"]]), jsondecode(file("tests/events/root-create-user.json"))["detail-type"])
      && contains(jsondecode(aws_cloudwatch_event_rule.root.event_pattern).detail.userIdentity.type, jsondecode(file("tests/events/root-create-user.json")).detail.userIdentity.type)
      && (try(jsondecode(aws_cloudwatch_event_rule.root.event_pattern).detail.userIdentity.invokedBy[0].exists, true) || !can(jsondecode(file("tests/events/root-create-user.json")).detail.userIdentity.invokedBy))
      && !contains(keys(jsondecode(aws_cloudwatch_event_rule.root.event_pattern).detail), "eventName")
    )
    error_message = "root-create-user must match."
  }

  assert {
    condition = (
      contains(lookup(jsondecode(aws_cloudwatch_event_rule.root.event_pattern), "source", [jsondecode(file("tests/events/root-delete-bucket.json")).source]), jsondecode(file("tests/events/root-delete-bucket.json")).source)
      && contains(try(jsondecode(aws_cloudwatch_event_rule.root.event_pattern)["detail-type"], [jsondecode(file("tests/events/root-delete-bucket.json"))["detail-type"]]), jsondecode(file("tests/events/root-delete-bucket.json"))["detail-type"])
      && contains(jsondecode(aws_cloudwatch_event_rule.root.event_pattern).detail.userIdentity.type, jsondecode(file("tests/events/root-delete-bucket.json")).detail.userIdentity.type)
      && (try(jsondecode(aws_cloudwatch_event_rule.root.event_pattern).detail.userIdentity.invokedBy[0].exists, true) || !can(jsondecode(file("tests/events/root-delete-bucket.json")).detail.userIdentity.invokedBy))
      && !contains(keys(jsondecode(aws_cloudwatch_event_rule.root.event_pattern).detail), "eventName")
    )
    error_message = "root-delete-bucket must match."
  }

  assert {
    condition = (
      contains(lookup(jsondecode(aws_cloudwatch_event_rule.root.event_pattern), "source", [jsondecode(file("tests/events/root-list-buckets.json")).source]), jsondecode(file("tests/events/root-list-buckets.json")).source)
      && contains(try(jsondecode(aws_cloudwatch_event_rule.root.event_pattern)["detail-type"], [jsondecode(file("tests/events/root-list-buckets.json"))["detail-type"]]), jsondecode(file("tests/events/root-list-buckets.json"))["detail-type"])
      && contains(jsondecode(aws_cloudwatch_event_rule.root.event_pattern).detail.userIdentity.type, jsondecode(file("tests/events/root-list-buckets.json")).detail.userIdentity.type)
      && (try(jsondecode(aws_cloudwatch_event_rule.root.event_pattern).detail.userIdentity.invokedBy[0].exists, true) || !can(jsondecode(file("tests/events/root-list-buckets.json")).detail.userIdentity.invokedBy))
      && !contains(keys(jsondecode(aws_cloudwatch_event_rule.root.event_pattern).detail), "eventName")
    )
    error_message = "root-list-buckets must match."
  }

  assert {
    condition = !(
      contains(lookup(jsondecode(aws_cloudwatch_event_rule.root.event_pattern), "source", [jsondecode(file("tests/events/user-console-login.json")).source]), jsondecode(file("tests/events/user-console-login.json")).source)
      && contains(try(jsondecode(aws_cloudwatch_event_rule.root.event_pattern)["detail-type"], [jsondecode(file("tests/events/user-console-login.json"))["detail-type"]]), jsondecode(file("tests/events/user-console-login.json"))["detail-type"])
      && contains(jsondecode(aws_cloudwatch_event_rule.root.event_pattern).detail.userIdentity.type, jsondecode(file("tests/events/user-console-login.json")).detail.userIdentity.type)
      && (try(jsondecode(aws_cloudwatch_event_rule.root.event_pattern).detail.userIdentity.invokedBy[0].exists, true) || !can(jsondecode(file("tests/events/user-console-login.json")).detail.userIdentity.invokedBy))
      && !contains(keys(jsondecode(aws_cloudwatch_event_rule.root.event_pattern).detail), "eventName")
    )
    error_message = "user-console-login must not match."
  }

  assert {
    condition = !(
      contains(lookup(jsondecode(aws_cloudwatch_event_rule.root.event_pattern), "source", [jsondecode(file("tests/events/user-create-user.json")).source]), jsondecode(file("tests/events/user-create-user.json")).source)
      && contains(try(jsondecode(aws_cloudwatch_event_rule.root.event_pattern)["detail-type"], [jsondecode(file("tests/events/user-create-user.json"))["detail-type"]]), jsondecode(file("tests/events/user-create-user.json"))["detail-type"])
      && contains(jsondecode(aws_cloudwatch_event_rule.root.event_pattern).detail.userIdentity.type, jsondecode(file("tests/events/user-create-user.json")).detail.userIdentity.type)
      && (try(jsondecode(aws_cloudwatch_event_rule.root.event_pattern).detail.userIdentity.invokedBy[0].exists, true) || !can(jsondecode(file("tests/events/user-create-user.json")).detail.userIdentity.invokedBy))
      && !contains(keys(jsondecode(aws_cloudwatch_event_rule.root.event_pattern).detail), "eventName")
    )
    error_message = "user-create-user must not match."
  }

  assert {
    condition = !(
      contains(lookup(jsondecode(aws_cloudwatch_event_rule.root.event_pattern), "source", [jsondecode(file("tests/events/service-on-behalf-of-root.json")).source]), jsondecode(file("tests/events/service-on-behalf-of-root.json")).source)
      && contains(try(jsondecode(aws_cloudwatch_event_rule.root.event_pattern)["detail-type"], [jsondecode(file("tests/events/service-on-behalf-of-root.json"))["detail-type"]]), jsondecode(file("tests/events/service-on-behalf-of-root.json"))["detail-type"])
      && contains(jsondecode(aws_cloudwatch_event_rule.root.event_pattern).detail.userIdentity.type, jsondecode(file("tests/events/service-on-behalf-of-root.json")).detail.userIdentity.type)
      && (try(jsondecode(aws_cloudwatch_event_rule.root.event_pattern).detail.userIdentity.invokedBy[0].exists, true) || !can(jsondecode(file("tests/events/service-on-behalf-of-root.json")).detail.userIdentity.invokedBy))
      && !contains(keys(jsondecode(aws_cloudwatch_event_rule.root.event_pattern).detail), "eventName")
    )
    error_message = "service-on-behalf-of-root must not match."
  }

  assert {
    condition     = aws_cloudwatch_event_rule.root.state == "ENABLED_WITH_ALL_CLOUDTRAIL_MANAGEMENT_EVENTS"
    error_message = "Read-only calls are only matched in this state."
  }

  assert {
    condition     = aws_cloudwatch_event_target.bus.arn == var.event_bus_arn
    error_message = "The target must be the alerts Region's bus."
  }

  assert {
    condition     = aws_iam_role.forward.name == "root-activity-forward-us-east-1"
    error_message = "The role name must carry the Region."
  }
}

run "refuses_its_own_region" {
  command = plan

  module {
    source = "./modules/root-forwarder"
  }

  variables {
    event_bus_arn = "arn:aws:events:us-east-1:111122223333:event-bus/default"
  }

  expect_failures = [aws_cloudwatch_event_rule.root]
}

run "refuses_a_custom_bus" {
  command = plan

  module {
    source = "./modules/root-forwarder"
  }

  variables {
    event_bus_arn = "arn:aws:events:eu-west-2:111122223333:event-bus/orders"
  }

  expect_failures = [var.event_bus_arn]
}
