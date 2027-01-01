# ----------------------------------------------------------------------
# root-forwarder — sends root-account activity from one Region to the
# event bus in the Region where the `alerts` module's rules run.
# ----------------------------------------------------------------------

data "aws_region" "current" {}

data "aws_caller_identity" "current" {}

locals {
  tags = merge({ Component = "root-forwarder" }, var.tags)

  target_region = split(":", var.event_bus_arn)[3]
}

resource "aws_cloudwatch_event_rule" "root" {
  name        = var.name
  description = "Root-account activity, forwarded to the alerts rules in ${local.target_region}."
  tags        = local.tags

  # ENABLED would skip read-only calls.
  state = "ENABLED_WITH_ALL_CLOUDTRAIL_MANAGEMENT_EVENTS"

  event_pattern = jsonencode({
    "detail-type" = [
      "AWS API Call via CloudTrail",
      "AWS Console Sign In via CloudTrail",
    ]
    detail = {
      userIdentity = {
        type      = ["Root"]
        invokedBy = [{ exists = false }]
      }
    }
  })

  lifecycle {
    precondition {
      condition     = data.aws_region.current.region != local.target_region
      error_message = "event_bus_arn is in this Region, so the rule would forward its own events. Deploy this module only in other Regions."
    }
  }
}

resource "aws_cloudwatch_event_target" "bus" {
  rule      = aws_cloudwatch_event_rule.root.name
  target_id = "alerts-region"
  arn       = var.event_bus_arn
  role_arn  = aws_iam_role.forward.arn
}

# IAM is global, so the Region keeps one instance's role from colliding
# with another's.
resource "aws_iam_role" "forward" {
  name               = "${var.name}-${data.aws_region.current.region}"
  description        = "Lets EventBridge forward root-account activity to the alerts Region."
  assume_role_policy = data.aws_iam_policy_document.trust.json
  tags               = local.tags
}

data "aws_iam_policy_document" "trust" {
  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["events.amazonaws.com"]
    }

    condition {
      test     = "StringEquals"
      variable = "aws:SourceAccount"
      values   = [data.aws_caller_identity.current.account_id]
    }
  }
}

resource "aws_iam_role_policy" "forward" {
  name   = "put-events"
  role   = aws_iam_role.forward.id
  policy = data.aws_iam_policy_document.forward.json
}

data "aws_iam_policy_document" "forward" {
  statement {
    effect    = "Allow"
    actions   = ["events:PutEvents"]
    resources = [var.event_bus_arn]
  }
}
