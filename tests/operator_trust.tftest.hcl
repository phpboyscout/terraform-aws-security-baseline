# Plans the role with the real provider, so the trust policy is the one AWS
# would get. Nothing here calls AWS.

provider "aws" {
  region                      = "eu-west-2"
  access_key                  = "test"
  secret_key                  = "test"
  skip_credentials_validation = true
  skip_metadata_api_check     = true
  skip_requesting_account_id  = true
}

variables {
  account_id = "111122223333"
  region     = "eu-west-2"
}

run "mfa_by_default" {
  command = plan

  module {
    source = "./modules/operator-role"
  }

  assert {
    condition = jsondecode(aws_iam_role.this.assume_role_policy).Statement[0].Condition == {
      Bool            = { "aws:MultiFactorAuthPresent" = "true" }
      NumericLessThan = { "aws:MultiFactorAuthAge" = "14400" }
    }
    error_message = "without identity_center_trust, the role must need a recent MFA sign-in"
  }
}

run "one_permission_set_and_one_user" {
  command = plan

  module {
    source = "./modules/operator-role"
  }

  variables {
    identity_center_trust = {
      permission_set = "EmergencyAdmin"
      user_name      = "emergency"
    }
  }

  assert {
    condition     = length(jsondecode(aws_iam_role.this.assume_role_policy).Statement) == 1
    error_message = "a second statement would be another way in"
  }

  assert {
    condition = jsondecode(aws_iam_role.this.assume_role_policy).Statement[0].Condition == {
      ArnLike = { "aws:PrincipalArn" = [
        "arn:aws:iam::111122223333:role/aws-reserved/sso.amazonaws.com/AWSReservedSSO_EmergencyAdmin_????????????????",
        "arn:aws:iam::111122223333:role/aws-reserved/sso.amazonaws.com/*/AWSReservedSSO_EmergencyAdmin_????????????????",
      ] }
      StringLike = { "aws:userid" = "*:emergency" }
    }
    error_message = "only that permission set, and only that user's session, may assume the role"
  }
}

run "no_mfa_needs_identity_center_trust" {
  command = plan

  module {
    source = "./modules/operator-role"
  }

  variables {
    require_mfa = false
  }

  expect_failures = [aws_iam_role.this]
}

run "wildcard_user_refused" {
  command = plan

  module {
    source = "./modules/operator-role"
  }

  variables {
    identity_center_trust = {
      permission_set = "EmergencyAdmin"
      user_name      = "*"
    }
  }

  expect_failures = [var.identity_center_trust]
}

run "wildcard_permission_set_refused" {
  command = plan

  module {
    source = "./modules/operator-role"
  }

  variables {
    identity_center_trust = {
      permission_set = "*"
      user_name      = "emergency"
    }
  }

  expect_failures = [var.identity_center_trust]
}
