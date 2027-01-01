# ----------------------------------------------------------------------
# alerts — SNS topic + email subscription + EventBridge rules wiring
# high-severity findings (GuardDuty, Security Hub) and root-account
# activity (sign-in, API calls) to a single email address.
# ----------------------------------------------------------------------

locals {
  tags = merge({ Component = "alerts" }, var.tags)
}

# ---------- KMS key for SNS message encryption -------------------------

resource "aws_kms_key" "sns" {
  description             = "CMK encrypting messages on the security alerts SNS topic."
  enable_key_rotation     = var.kms_enable_key_rotation
  deletion_window_in_days = var.kms_deletion_window_in_days
  policy                  = data.aws_iam_policy_document.sns_kms.json
  tags                    = local.tags
}

resource "aws_kms_alias" "sns" {
  name          = "alias/${var.kms_alias}"
  target_key_id = aws_kms_key.sns.key_id
}

data "aws_iam_policy_document" "sns_kms" {
  # checkov:skip=CKV_AWS_111:kms:* on the CMK for the account root is the AWS-documented pattern; narrowing it risks an unrecoverable lockout from the key.
  # checkov:skip=CKV_AWS_109:Same as CKV_AWS_111 — root account requires full control of the CMK.
  # checkov:skip=CKV_AWS_356:kms:* with Resource:* on the key itself is the only way to express "root has full control"; the policy IS the key.
  statement {
    sid    = "AllowAccountRootAdmin"
    effect = "Allow"
    principals {
      type        = "AWS"
      identifiers = ["arn:aws:iam::${var.account_id}:root"]
    }
    actions   = ["kms:*"]
    resources = ["*"]
  }

  # EventBridge needs to encrypt messages it puts onto the topic.
  statement {
    sid    = "AllowEventBridgePublishViaTopic"
    effect = "Allow"
    principals {
      type        = "Service"
      identifiers = ["events.amazonaws.com"]
    }
    actions = [
      "kms:GenerateDataKey",
      "kms:Decrypt",
    ]
    resources = ["*"]
    condition {
      test     = "StringEquals"
      variable = "aws:SourceAccount"
      values   = [var.account_id]
    }
  }

  # CloudWatch publishes alarms as itself, so it needs the key as well as the topic.
  statement {
    sid    = "AllowCloudWatchPublishViaTopic"
    effect = "Allow"
    principals {
      type        = "Service"
      identifiers = ["cloudwatch.amazonaws.com"]
    }
    actions = [
      "kms:GenerateDataKey*",
      "kms:Decrypt",
    ]
    resources = ["*"]
    condition {
      test     = "StringEquals"
      variable = "aws:SourceAccount"
      values   = [var.account_id]
    }
  }
}

# ---------- SNS topic + email subscription ----------------------------

resource "aws_sns_topic" "this" {
  name              = var.topic_name
  kms_master_key_id = aws_kms_key.sns.arn
  tags              = local.tags
}

resource "aws_sns_topic_subscription" "email" {
  topic_arn = aws_sns_topic.this.arn
  protocol  = "email"
  endpoint  = var.alerts_email

  # AWS sends a confirmation email; the subscription stays
  # PendingConfirmation until confirmed (see the README). tofu plan won't detect the
  # eventual confirmation; that's expected.
}

resource "aws_sns_topic_policy" "this" {
  arn    = aws_sns_topic.this.arn
  policy = data.aws_iam_policy_document.topic.json
}

data "aws_iam_policy_document" "topic" {
  # Account principals retain full control of the topic (default
  # behaviour without an explicit policy; we replicate it so adding
  # other Allow statements doesn't strip it). Actions are listed
  # explicitly, not as sns:* — an SNS topic resource policy rejects the
  # account-scoped actions (sns:CreateTopic, sns:ListTopics, …) that
  # sns:* pulls in, with "action out of service scope".
  statement {
    sid    = "AllowAccountFullControl"
    effect = "Allow"
    principals {
      type        = "AWS"
      identifiers = ["arn:aws:iam::${var.account_id}:root"]
    }
    actions = [
      "sns:AddPermission",
      "sns:DeleteTopic",
      "sns:GetTopicAttributes",
      "sns:ListSubscriptionsByTopic",
      "sns:Publish",
      "sns:RemovePermission",
      "sns:SetTopicAttributes",
      "sns:Subscribe",
    ]
    resources = [aws_sns_topic.this.arn]
  }

  # EventBridge publishes events from the rules below.
  statement {
    sid    = "AllowEventBridgePublish"
    effect = "Allow"
    principals {
      type        = "Service"
      identifiers = ["events.amazonaws.com"]
    }
    actions   = ["sns:Publish"]
    resources = [aws_sns_topic.this.arn]
    condition {
      test     = "StringEquals"
      variable = "aws:SourceAccount"
      values   = [var.account_id]
    }
  }

  statement {
    sid    = "AllowCloudWatchPublish"
    effect = "Allow"
    principals {
      type        = "Service"
      identifiers = ["cloudwatch.amazonaws.com"]
    }
    actions   = ["sns:Publish"]
    resources = [aws_sns_topic.this.arn]
    condition {
      test     = "StringEquals"
      variable = "aws:SourceAccount"
      values   = [var.account_id]
    }
  }
}

# ---------- EventBridge rules -----------------------------------------

# Every rule sets `state`: when it is unset, the provider hides a rule that
# was disabled by hand from the plan.

# GuardDuty findings of severity HIGH (>= 7.0) or CRITICAL (>= 9.0).
# AWS only emits one HIGH/CRITICAL band — they're both numeric ≥ 7 in
# the GuardDuty schema.
resource "aws_cloudwatch_event_rule" "guardduty" {
  count = var.enable_guardduty_finding_rule ? 1 : 0

  name        = "${var.topic_name}-guardduty-high"
  description = "GuardDuty findings of severity HIGH or CRITICAL."
  tags        = local.tags
  state       = "ENABLED"

  event_pattern = jsonencode({
    source        = ["aws.guardduty"]
    "detail-type" = ["GuardDuty Finding"]
    detail = {
      severity = [{ numeric = [">=", 7] }]
    }
  })
}

resource "aws_cloudwatch_event_target" "guardduty_to_sns" {
  count = var.enable_guardduty_finding_rule ? 1 : 0

  rule      = aws_cloudwatch_event_rule.guardduty[0].name
  target_id = "sns"
  arn       = aws_sns_topic.this.arn
}

# Security Hub findings of severity HIGH or CRITICAL, EXCLUDING those
# imported from GuardDuty (deduped — they're already alerted via the
# guardduty rule above).
resource "aws_cloudwatch_event_rule" "securityhub" {
  count = var.enable_securityhub_finding_rule ? 1 : 0

  name        = "${var.topic_name}-securityhub-high"
  description = "Security Hub findings of severity HIGH or CRITICAL (excluding GuardDuty-sourced)."
  tags        = local.tags
  state       = "ENABLED"

  event_pattern = jsonencode({
    source        = ["aws.securityhub"]
    "detail-type" = ["Security Hub Findings - Imported"]
    detail = {
      findings = {
        Severity = {
          Label = ["HIGH", "CRITICAL"]
        }
        ProductFields = {
          "aws/securityhub/ProductName" = [{ "anything-but" = "GuardDuty" }]
        }
      }
    }
  })
}

resource "aws_cloudwatch_event_target" "securityhub_to_sns" {
  count = var.enable_securityhub_finding_rule ? 1 : 0

  rule      = aws_cloudwatch_event_rule.securityhub[0].name
  target_id = "sns"
  arn       = aws_sns_topic.this.arn
}

# Root-account console sign-in. AWS records it in us-east-1, us-east-2 or
# us-west-2 only; modules/root-forwarder brings it here from there.
resource "aws_cloudwatch_event_rule" "root_login" {
  count = var.enable_root_login_rule ? 1 : 0

  name        = "${var.topic_name}-root-login"
  description = "Root-account console sign-in."
  tags        = local.tags
  state       = "ENABLED"

  event_pattern = jsonencode({
    source        = ["aws.signin"]
    "detail-type" = ["AWS Console Sign In via CloudTrail"]
    detail = {
      userIdentity = {
        type = ["Root"]
      }
    }
  })
}

resource "aws_cloudwatch_event_target" "root_login_to_sns" {
  count = var.enable_root_login_rule ? 1 : 0

  rule      = aws_cloudwatch_event_rule.root_login[0].name
  target_id = "sns"
  arn       = aws_sns_topic.this.arn
}

# Root-account API calls. `source` is left out on purpose: it names the
# service that was called, so any value would drop calls to the others.
resource "aws_cloudwatch_event_rule" "root_api" {
  count = var.enable_root_api_rule ? 1 : 0

  name        = "${var.topic_name}-root-api"
  description = "Root-account API call (excluding console sign-in)."
  tags        = local.tags

  # ENABLED would skip read-only calls.
  state = "ENABLED_WITH_ALL_CLOUDTRAIL_MANAGEMENT_EVENTS"

  event_pattern = jsonencode({
    "detail-type" = ["AWS API Call via CloudTrail"]
    detail = {
      userIdentity = {
        type = ["Root"]
        # Calls AWS services make on root's behalf are not root activity.
        invokedBy = [{ exists = false }]
      }
    }
  })
}

resource "aws_cloudwatch_event_target" "root_api_to_sns" {
  count = var.enable_root_api_rule ? 1 : 0

  rule      = aws_cloudwatch_event_rule.root_api[0].name
  target_id = "sns"
  arn       = aws_sns_topic.this.arn
}

# Changes that would stop the trail or these alerts. A disabled rule can't
# report itself; see "What it can't report" in the README.
resource "aws_cloudwatch_event_rule" "tampering" {
  count = var.enable_tampering_rule ? 1 : 0

  name        = "${var.topic_name}-tampering"
  description = "CloudTrail logging or this module's alerting was changed or stopped."
  tags        = local.tags
  state       = "ENABLED"

  event_pattern = jsonencode({
    "detail-type" = ["AWS API Call via CloudTrail"]
    detail = {
      "$or" = [
        {
          eventSource = ["cloudtrail.amazonaws.com"]
          eventName   = ["StopLogging", "DeleteTrail", "UpdateTrail", "PutEventSelectors"]
        },
        {
          eventSource       = ["events.amazonaws.com"]
          eventName         = ["DisableRule", "DeleteRule", "PutRule"]
          requestParameters = { name = [{ prefix = "${var.topic_name}-" }] }
        },
        {
          eventSource       = ["events.amazonaws.com"]
          eventName         = ["RemoveTargets", "PutTargets"]
          requestParameters = { rule = [{ prefix = "${var.topic_name}-" }] }
        },
        {
          eventSource       = ["sns.amazonaws.com"]
          eventName         = ["DeleteTopic", "SetTopicAttributes"]
          requestParameters = { topicArn = [aws_sns_topic.this.arn] }
        },
        {
          eventSource       = ["sns.amazonaws.com"]
          eventName         = ["Unsubscribe", "SetSubscriptionAttributes"]
          requestParameters = { subscriptionArn = [{ prefix = "${aws_sns_topic.this.arn}:" }] }
        },
        {
          eventSource = ["kms.amazonaws.com"]
          eventName   = ["ScheduleKeyDeletion", "DisableKey", "PutKeyPolicy"]
        },
      ]
    }
  })
}

resource "aws_cloudwatch_event_target" "tampering_to_sns" {
  count = var.enable_tampering_rule ? 1 : 0

  rule      = aws_cloudwatch_event_rule.tampering[0].name
  target_id = "sns"
  arn       = aws_sns_topic.this.arn
}
