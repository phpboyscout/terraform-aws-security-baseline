# Minimal caller of terraform-aws-security-baseline. The four required
# inputs plus a `tags` map; every sub-module enabled at its default
# settings.
#
# `source = "../../"` references the root module directly so this
# example can be validated in CI without resolving the remote registry source.
# Real callers would write:
#
#   source  = "gitlab.com/phpboyscout/security-baseline/aws"
#   version = "~> 0.4.0" # pre-1.0, a minor release may break: take patches only

module "security_baseline" {
  source = "../../"

  account_id   = var.account_id
  region       = var.region
  project_name = var.project_name
  alerts_email = var.alerts_email

  tags = {
    Stack = "security-baseline-example"
  }
}
