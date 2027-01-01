# `alerts`

SNS topic + email subscription + EventBridge rules wiring high-severity
findings (GuardDuty, Security Hub) and root-account activity (sign-in,
API calls) to a single email address.

## What you get

- `aws_sns_topic` — KMS-encrypted with a dedicated customer CMK,
  with a topic policy that allows the EventBridge service principal
  to publish (scoped via `aws:SourceAccount`).
- `aws_sns_topic_subscription` — email subscription, which someone
  must [confirm](#confirm-the-subscription).
- `aws_kms_key` + `aws_kms_alias` — dedicated CMK so the alerts
  topic doesn't share encryption with the audit / config history.
- `aws_cloudwatch_event_rule`s, each gated by an `enable_*`
  toggle:
  - `<topic>-guardduty-high` — GuardDuty findings of severity ≥ 7
    (HIGH or CRITICAL).
  - `<topic>-securityhub-high` — Security Hub findings of severity
    HIGH or CRITICAL, **excluding** GuardDuty-sourced findings to
    avoid duplicate alerts when the GuardDuty integration imports
    them into Security Hub.
  - `<topic>-root-login` — root-account console sign-in events.
  - `<topic>-root-api` — root-account API calls to any service,
    read-only ones included.
  - `<topic>-tampering` — changes that would stop CloudTrail or these
    alerts.

Each rule has a target wired to the SNS topic.

## Usage

```hcl
module "alerts" {
  source  = "gitlab.com/phpboyscout/security-baseline/aws//modules/alerts"
  version = "~> 0.4.0" # pre-1.0, a minor release may break: take patches only

  account_id   = "111122223333"
  alerts_email = "alerts@example.com"

  tags = {
    Project    = "example"
    ManagedBy  = "opentofu"
    Repository = "example-org/example-repo"
  }
}
```

## Confirm the subscription

AWS emails the address a confirmation link, and sends no alerts until the
subscription is confirmed. Don't click the link. Clicking it leaves an unsubscribe
link in every alert that works for anyone who opens it, mail scanners included.

Copy the link's address instead, take the value after `Token=`, and run:

```sh
aws sns confirm-subscription \
  --topic-arn "arn:aws:sns:eu-west-2:111122223333:security-alerts" \
  --token "<token>" \
  --authenticate-on-unsubscribe true
```

Use your own topic's ARN, from the `topic_arn` output.

## Which Regions the root rules need

EventBridge sees a CloudTrail event only in the Region that recorded it.
A multi-region trail collects every Region's events into one bucket, but
doesn't copy them to other Regions' event buses. So the two root rules
see only their own Region, and these happen elsewhere:

- **Root sign-in** is recorded in `us-east-1`, `us-east-2` or
  `us-west-2` ([AWS](https://docs.aws.amazon.com/awscloudtrail/latest/userguide/cloudtrail-event-reference-aws-console-sign-in-events.html)).
- **IAM and other global services** record their calls in `us-east-1`.
- **Any other Region** records the calls made to it.

Deploy [`root-forwarder`](../root-forwarder/) in each of those three
Regions, apart from the one this module is in. It sends root activity to
this module's Region, where these rules raise the alert.

Read-only calls count too, so browsing the console as root sends many
emails. Calls an AWS service makes on root's behalf don't.

## Changes to the trail or the alerts

The tampering rule raises an alert when someone:

- stops, deletes or changes a CloudTrail trail;
- disables, deletes or rewrites one of this module's rules or targets;
- deletes this module's topic, or changes the topic or its subscription;
- disables a KMS key, schedules one for deletion, or changes its policy.
  A policy change can stop the logs by shutting CloudTrail out of its key.

Your own deploys raise it too, when they make one of these changes. It
covers this Region only.

### What it can't report

It can't report its own shutdown. Once the rule is disabled, its target
removed, or the topic or its key broken, no email goes out. For cover
against that, add one of these yourself:

- a policy that denies these calls to everyone but your deploy role, such
  as an SCP;
- a scheduled test message, so that silence means something is wrong.

We haven't tested whether it sees someone click the unsubscribe link in an
alert email. Confirming the subscription with
`--authenticate-on-unsubscribe true` in the AWS CLI makes that link useless.

A rule disabled by hand shows as a change in the next `tofu plan`.

## Adding more alert sources

Point your own EventBridge rules at the `topic_arn` output. The topic and its key
already accept EventBridge from this account.

**CloudWatch alarms don't arrive yet.** Neither the topic nor its key lets
CloudWatch publish, so an alarm with this topic in `alarm_actions` changes state
and no email is sent
([#9](https://gitlab.com/phpboyscout/iac/terraform-aws-security-baseline/-/issues/9)).

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
| ---- | ------- |
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.5.0 |
| <a name="requirement_aws"></a> [aws](#requirement\_aws) | >= 6.70, < 7.0 |

## Providers

| Name | Version |
| ---- | ------- |
| <a name="provider_aws"></a> [aws](#provider\_aws) | >= 6.70, < 7.0 |

## Resources

| Name | Type |
| ---- | ---- |
| [aws_cloudwatch_event_rule.guardduty](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudwatch_event_rule) | resource |
| [aws_cloudwatch_event_rule.root_api](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudwatch_event_rule) | resource |
| [aws_cloudwatch_event_rule.root_login](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudwatch_event_rule) | resource |
| [aws_cloudwatch_event_rule.securityhub](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudwatch_event_rule) | resource |
| [aws_cloudwatch_event_rule.tampering](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudwatch_event_rule) | resource |
| [aws_cloudwatch_event_target.guardduty_to_sns](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudwatch_event_target) | resource |
| [aws_cloudwatch_event_target.root_api_to_sns](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudwatch_event_target) | resource |
| [aws_cloudwatch_event_target.root_login_to_sns](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudwatch_event_target) | resource |
| [aws_cloudwatch_event_target.securityhub_to_sns](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudwatch_event_target) | resource |
| [aws_cloudwatch_event_target.tampering_to_sns](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudwatch_event_target) | resource |
| [aws_kms_alias.sns](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/kms_alias) | resource |
| [aws_kms_key.sns](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/kms_key) | resource |
| [aws_sns_topic.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/sns_topic) | resource |
| [aws_sns_topic_policy.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/sns_topic_policy) | resource |
| [aws_sns_topic_subscription.email](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/sns_topic_subscription) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_account_id"></a> [account\_id](#input\_account\_id) | AWS account ID. Used in topic policy conditions and rule source-account scoping. | `string` | n/a | yes |
| <a name="input_alerts_email"></a> [alerts\_email](#input\_alerts\_email) | Email address subscribed to the alerts topic. AWS will send a confirmation email on first apply — the subscription is `PendingConfirmation` until confirmed; the README shows how. | `string` | n/a | yes |
| <a name="input_enable_guardduty_finding_rule"></a> [enable\_guardduty\_finding\_rule](#input\_enable\_guardduty\_finding\_rule) | Whether to create an EventBridge rule forwarding GuardDuty findings of severity HIGH or CRITICAL (numeric ≥ 7) to the alerts topic. | `bool` | `true` | no |
| <a name="input_enable_root_api_rule"></a> [enable\_root\_api\_rule](#input\_enable\_root\_api\_rule) | Whether to create an EventBridge rule alerting on any API call made by the root user, read-only calls included. It sees calls recorded in its own Region. IAM and other global services record theirs in us-east-1, which `modules/root-forwarder` covers. | `bool` | `true` | no |
| <a name="input_enable_root_login_rule"></a> [enable\_root\_login\_rule](#input\_enable\_root\_login\_rule) | Whether to create an EventBridge rule alerting on root-account console sign-in events. AWS records root sign-ins only in us-east-1, us-east-2 or us-west-2, so outside those Regions also deploy `modules/root-forwarder` in each of the three. | `bool` | `true` | no |
| <a name="input_enable_securityhub_finding_rule"></a> [enable\_securityhub\_finding\_rule](#input\_enable\_securityhub\_finding\_rule) | Whether to create an EventBridge rule forwarding Security Hub findings of severity HIGH or CRITICAL to the alerts topic. Excludes GuardDuty-sourced findings (deduped — they fire via the GuardDuty rule). | `bool` | `true` | no |
| <a name="input_enable_tampering_rule"></a> [enable\_tampering\_rule](#input\_enable\_tampering\_rule) | Whether to create an EventBridge rule alerting when someone stops, changes or deletes a CloudTrail trail, changes or deletes this module's rules, topic or subscription, or disables any KMS key in the Region, schedules its deletion or changes its policy. It also fires when tofu makes those changes. | `bool` | `true` | no |
| <a name="input_kms_alias"></a> [kms\_alias](#input\_kms\_alias) | Alias for the SNS-encryption CMK, without the `alias/` prefix. | `string` | `"sns-alerts"` | no |
| <a name="input_kms_deletion_window_in_days"></a> [kms\_deletion\_window\_in\_days](#input\_kms\_deletion\_window\_in\_days) | Days the SNS CMK lingers in PendingDeletion if scheduled for deletion. AWS-allowed range is 7-30. | `number` | `30` | no |
| <a name="input_kms_enable_key_rotation"></a> [kms\_enable\_key\_rotation](#input\_kms\_enable\_key\_rotation) | Whether AWS automatically rotates the SNS CMK's key material annually. | `bool` | `true` | no |
| <a name="input_tags"></a> [tags](#input\_tags) | Tags applied to every taggable resource this module creates. Merged on top of the consuming provider's `default_tags` — module-supplied tags win on key conflict. | `map(string)` | `{}` | no |
| <a name="input_topic_name"></a> [topic\_name](#input\_topic\_name) | Name of the SNS alerts topic. | `string` | `"security-alerts"` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_kms_alias_name"></a> [kms\_alias\_name](#output\_kms\_alias\_name) | Full alias of the SNS-encryption CMK (with `alias/` prefix). |
| <a name="output_kms_key_arn"></a> [kms\_key\_arn](#output\_kms\_key\_arn) | ARN of the customer-managed CMK encrypting messages on the alerts topic. |
| <a name="output_subscription_pending_confirmation"></a> [subscription\_pending\_confirmation](#output\_subscription\_pending\_confirmation) | Reminder that the email subscription requires manual confirmation by the recipient on first apply. Always true at apply time; AWS confirms out-of-band. |
| <a name="output_topic_arn"></a> [topic\_arn](#output\_topic\_arn) | ARN of the security alerts SNS topic. Your own EventBridge rules can target it; CloudWatch alarms cannot publish to it yet (see the alerts README). |
| <a name="output_topic_name"></a> [topic\_name](#output\_topic\_name) | Name of the alerts topic. |
<!-- END_TF_DOCS -->
