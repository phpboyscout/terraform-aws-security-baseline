# `root-forwarder`

Sends root-account activity (console sign-in and API calls) from one
Region to the Region where [`alerts`](../alerts/) runs, so its root rules
can raise the alert.

AWS records a root sign-in only in `us-east-1`, `us-east-2` or
`us-west-2`, and an EventBridge rule sees only its own Region. Deploy this
module in each of the three, apart from the one `alerts` is in.

## Usage

```hcl
provider "aws" {
  alias  = "us_east_1"
  region = "us-east-1"
}

module "root_forwarder_us_east_1" {
  source  = "gitlab.com/phpboyscout/security-baseline/aws//modules/root-forwarder"
  version = "~> 0.4.0" # pre-1.0, a minor release may break: take patches only

  providers = { aws = aws.us_east_1 }

  event_bus_arn = "arn:aws:events:eu-west-2:111122223333:event-bus/default"
}
```

Repeat it for `us-east-2` and `us-west-2`. A policy that denies those
Regions must allow EventBridge there.

It creates a rule, its target, and an IAM role that can only put events on
that one bus. AWS charges for events sent to another Region, by the event.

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
| [aws_cloudwatch_event_rule.root](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudwatch_event_rule) | resource |
| [aws_cloudwatch_event_target.bus](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudwatch_event_target) | resource |
| [aws_iam_role.forward](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_role) | resource |
| [aws_iam_role_policy.forward](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_role_policy) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_event_bus_arn"></a> [event\_bus\_arn](#input\_event\_bus\_arn) | ARN of the default event bus in the Region where the `alerts` module is deployed, e.g. `arn:aws:events:eu-west-2:111122223333:event-bus/default`. | `string` | n/a | yes |
| <a name="input_name"></a> [name](#input\_name) | Name of the EventBridge rule. The IAM role takes the same name with the Region appended. | `string` | `"root-activity-forward"` | no |
| <a name="input_tags"></a> [tags](#input\_tags) | Tags applied to every taggable resource this module creates. | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_role_arn"></a> [role\_arn](#output\_role\_arn) | ARN of the IAM role EventBridge uses to forward events. |
| <a name="output_rule_arn"></a> [rule\_arn](#output\_rule\_arn) | ARN of the forwarding EventBridge rule. |
<!-- END_TF_DOCS -->
