---
title: terraform-aws-security-baseline
description: "Opinionated AWS security baseline for OpenTofu: six sub-modules, no framework."
date: 2026-05-06
tags: [overview, introduction]
authors: [Matt Cockayne <matt@phpboyscout.com>]
hide:
  - navigation
---

# terraform-aws-security-baseline

A reusable OpenTofu/Terraform module that hardens an AWS account
*post-bootstrap*. Sibling to
[`terraform-aws-bootstrap`][bootstrap]: that module produces the bare
minimum needed for the next `tofu apply` (state backend, CI OIDC for
GitHub Actions or GitLab CI, automation role); this one runs second and brings the account up to
"ready for workloads".

Six sub-modules, no framework, no labels conventions:

- **`account-hardening`**: password policy, S3 public-access block,
  EBS default encryption + CMK, optional alias adoption.
- **`audit-logging`**: multi-region CloudTrail + KMS-encrypted log
  bucket.
- **`aws-config`**: Config recorder + delivery channel + history
  bucket.
- **`threat-detection`**: GuardDuty + Security Hub + Access Analyzer.
- **`alerts`**: SNS topic + EventBridge rules for HIGH/CRITICAL
  findings + root-account alarms.
- **`operator-role`**: `InfraAdmin` with MFA-required trust + a
  configurable region-restriction policy.

A seventh, **`root-forwarder`**, is deployed on its own in other Regions.
It sends root-account activity to the Region where `alerts` runs.

Each sub-module is gated by a corresponding `enable_*` toggle so
callers can compose à la carte.

## Start here

- **[Before you start](https://gitlab.com/phpboyscout/iac/terraform-aws-security-baseline#before-you-start)**:
  what applying it does to the whole account, what it costs, and how to undo a
  trial.
- **[Quick start](https://gitlab.com/phpboyscout/iac/terraform-aws-security-baseline#quick-start)**:
  a complete configuration to copy.
- **[Master spec](development/specs/2026-05-06-security-baseline-v0.1.md)**:
  scope decisions, sub-module breakdown, rejected alternatives,
  open-question resolutions, multi-cloud roadmap.
- **[Engineering standards](development/engineering-standards.md)**:
  module conventions, the tag-propagation rule, naming, security
  defaults.

## Related projects

- **[`phpboyscout/terraform-aws-bootstrap`][bootstrap]**: the
  pre-baseline module.
- The first user of both modules is a private repository that defines
  the AWS account supporting `go-tool-base` and `rust-tool-base`.

[bootstrap]: https://gitlab.com/phpboyscout/iac/terraform-aws-bootstrap

## Further reading

The blog carries a curated route through this subject: **[Infrastructure with AWS and OpenTofu](https://phpboyscout.uk/topics/infrastructure/)** collects
everything written about it, ordered so you can start at the beginning rather
than newest-first.

!!! tip "Ask phpbotscout"

    ![phpbotscout](https://phpboyscout.uk/images/projects/logo-phpbotscout.png){ width="84" align=left style="border-radius:10px;margin-right:1rem" }

    He answers questions about the projects over on the Discord, citing the docs
    where they already cover it, and offering to raise an issue where they don't.
    Bring a bug, an idea, or a questionable engineering decision.

    [Join the Discord](https://discord.gg/mQzGbmGyzZ){ .md-button .md-button--primary }
