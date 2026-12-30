<!--
  Keep the title and badges OUTSIDE the centered <div>: the Terraform Registry's markdown renderer
  does not parse markdown inside an HTML block, so a # heading or [![badge]] in the div renders as
  literal text on the registry. Only the logo (HTML) goes in the div.
-->
<div align="center">
  <a href="https://libredevops.org">
    <picture>
      <source media="(prefers-color-scheme: dark)" srcset="https://libredevops.org/assets/libre-devops-white.png">
      <img alt="Libre DevOps" src="https://libredevops.org/assets/libre-devops-black.png" width="300">
    </picture>
  </a>
</div>

# Terraform AWS Resource Group

AWS resource groups keyed by name, with a tags output that puts whatever you build next in the group.

[![CI](https://github.com/libre-devops/terraform-aws-resource-group/actions/workflows/ci.yml/badge.svg)](https://github.com/libre-devops/terraform-aws-resource-group/actions/workflows/ci.yml)
[![Release](https://img.shields.io/github/v/release/libre-devops/terraform-aws-resource-group?sort=semver&label=release)](https://github.com/libre-devops/terraform-aws-resource-group/releases/latest)
[![Terraform Registry](https://img.shields.io/badge/registry-libre--devops-7B42BC?logo=terraform&logoColor=white)](https://registry.terraform.io/namespaces/libre-devops)
[![License](https://img.shields.io/github/license/libre-devops/terraform-aws-resource-group)](./LICENSE)

---

## Overview

An AWS resource group does not hold resources. It is a saved query, and whatever matches the query
is a member. Deleting a group deletes nothing else, and a resource can be in many groups.

This module gives each group a default query: everything tagged `ResourceGroup = <group name>`. Its
`tags` output is your tags plus that one tag for each group, so passing it on is what puts a
resource in the group:

| Output | Use |
|--------|-----|
| `tags["<group name>"]` | pass to the modules that build your resources; what they create is in the group |
| `membership_tags["<group name>"]` | the one membership tag on its own |
| `arns`, `names`, `regions`, `queries` | the groups themselves |

A group can have a different membership instead (one of these for each group):

| Input | Membership |
|-------|------------|
| `tag_filters` | tag keys and the values to match, in place of the membership tag |
| `resource_query` | a whole tag query as JSON |
| `configuration` | a service configuration, for a group whose members a service manages (for example an EC2 Capacity Reservation pool) |

`resource_type_filters` narrows a tag query to resource types such as `AWS::S3::Bucket`.
`membership_tag_key` renames the `ResourceGroup` tag.

A group lists resources of its own region only. For another region, call the module again with
`region`. The aws provider takes tag queries only: a CloudFormation stack query is refused at plan.

## Azure equivalent

| Azure | AWS | Notes |
|-------|-----|-------|
| Azure Resource Manager resource groups | AWS Resource Groups | An Azure resource group is a container: a resource is in exactly one, and deleting the group deletes it. An AWS group is a saved query over tags: a resource can be in several or in none, and deleting the group deletes nothing. |
| Azure RBAC (a role assignment at resource group scope) | AWS IAM (a policy condition on a tag) | An AWS group is not a scope for permissions. The nearest is a condition on the membership tag, `aws:ResourceTag/ResourceGroup`, which this module does not write. |

Libre DevOps Azure module: [terraform-azurerm-rg](https://github.com/libre-devops/terraform-azurerm-rg).

## Usage

```hcl
module "tags" {
  source  = "libre-devops/tags/aws"
  version = "~> 6.0"

  cost_centre = var.cost_centre
  owner       = var.owner
}

module "rg" {
  source  = "libre-devops/resource-group/aws"
  version = "~> 6.0"

  tags = module.tags.tags

  resource_groups = {
    (local.rg_name) = {}
  }
}

# Whatever is built with the group's tags is in the group.
module "next" {
  source = "libre-devops/<module>/aws"

  tags = module.rg.tags[local.rg_name]
}
```

## Examples

- [`examples/minimal`](./examples/minimal) - one resource group, required inputs only.
- [`examples/complete`](./examples/complete) - every kind of membership, with the tags output
  passed on.

## Developing

Local work needs **PowerShell 7+** and **[`just`](https://github.com/casey/just)**, because the recipes
wrap the [LibreDevOpsHelpers](https://www.powershellgallery.com/packages/LibreDevOpsHelpers)
PowerShell module (the same engine the `libre-devops/terraform-aws` action runs in CI). Install
just with `brew install just`, or `uv tool add rust-just` then `uv run just <recipe>`.

Run `just` to list recipes: `just update-ldo-pwsh` (install or force-update LibreDevOpsHelpers from
PSGallery), `just validate`, `just scan` (Trivy only), `just pwsh-analyze` (PSScriptAnalyzer only),
`just schema-coverage` (every provider argument and block exposed; needs uv), `just plan`,
`just apply`, `just destroy`, `just e2e`, `just test`, and `just docs` (the plan/apply/destroy
recipes mirror the action; `just e2e` applies an example then always destroys it, defaulting to
`minimal`, so nothing is left running). Releasing is also `just`:
`just increment-release [patch|minor|major]` bumps, tags, and publishes a GitHub release, and the
Terraform Registry picks up the tag.

## Security scan exceptions

This module is scanned with [Trivy](https://github.com/aquasecurity/trivy); HIGH and CRITICAL
findings fail the build. Any waiver is a deliberate, reviewed decision, never a way to quiet a
finding that should be fixed. Waivers live in [`.trivyignore.yaml`](./.trivyignore.yaml) (the
machine-applied source of truth, passed to Trivy with `--ignorefile`) and are mirrored in the table
below so the reason is auditable.

| Trivy ID | Resource | Finding | Justification |
|----------|----------|---------|---------------|
| _None_   |          |         |               |

To add an exception: add an entry to `.trivyignore.yaml` (`id`, optional `paths` to scope it, and a
`statement` recording why), then add a matching row here. Both the file and this table are reviewed
in the pull request.

## Reference

The Requirements, Providers, Inputs, Outputs, and Resources below are generated by `terraform-docs`.
