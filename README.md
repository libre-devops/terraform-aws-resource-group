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

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
| ---- | ------- |
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.17.0, < 2.0.0 |
| <a name="requirement_aws"></a> [aws](#requirement\_aws) | >= 6.0.0, < 7.0.0 |

## Providers

| Name | Version |
| ---- | ------- |
| <a name="provider_aws"></a> [aws](#provider\_aws) | >= 6.0.0, < 7.0.0 |

## Modules

No modules.

## Resources

| Name | Type |
| ---- | ---- |
| [aws_resourcegroups_group.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/resourcegroups_group) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_membership_tag_key"></a> [membership\_tag\_key](#input\_membership\_tag\_key) | Key of the tag that makes a resource a member of a group. A group with no query of its own lists everything tagged <membership\_tag\_key> = <group name>. | `string` | `"ResourceGroup"` | no |
| <a name="input_region"></a> [region](#input\_region) | Region to create the groups in. Unset means the provider's region. A group lists resources of its own region only. | `string` | `null` | no |
| <a name="input_resource_groups"></a> [resource\_groups](#input\_resource\_groups) | Resource groups to create, keyed by group name. A group is a saved query: it holds nothing, and<br/>deleting it deletes no resources.<br/><br/>With nothing else set, a group lists every supported resource tagged<br/><membership\_tag\_key> = <group name>. Pass the module's tags output for that group to the modules<br/>that build your resources (tags = module.rg.tags["<group name>"]) and what they create is in<br/>the group.<br/><br/>Set one of these for a different membership:<br/>- tag\_filters: tag keys with the values to match, in place of the membership tag. A resource<br/>  must match every key. An empty list of values matches any value of that key.<br/>- resource\_query: a whole tag query as a JSON string, when tag\_filters and<br/>  resource\_type\_filters cannot say it. type takes TAG\_FILTERS\_1\_0, the only one the provider<br/>  accepts.<br/>- configuration: a service configuration (for example AWS::EC2::CapacityReservationPool), for a<br/>  group whose members a service manages. Such a group has no query.<br/><br/>resource\_type\_filters narrows the default and tag\_filters queries to resource types (for example<br/>AWS::S3::Bucket); the default is AWS::AllSupported. tags are added to the module's tags on the<br/>group itself. timeouts sets the create and update timeouts; each key left unset uses the<br/>provider's default.<br/><br/>description takes letters, digits, spaces, underscores, dots and hyphens only, up to 1024<br/>characters: AWS refuses anything else, a comma or an apostrophe included, when the group is<br/>created. | <pre>map(object({<br/>    description           = optional(string)<br/>    tag_filters           = optional(map(list(string)))<br/>    resource_type_filters = optional(list(string), ["AWS::AllSupported"])<br/><br/>    resource_query = optional(object({<br/>      query = string<br/>      type  = optional(string, "TAG_FILTERS_1_0")<br/>    }))<br/><br/>    configuration = optional(list(object({<br/>      type = string<br/>      parameters = optional(list(object({<br/>        name   = string<br/>        values = list(string)<br/>      })), [])<br/>    })), [])<br/><br/>    tags = optional(map(string), {})<br/><br/>    timeouts = optional(object({<br/>      create = optional(string)<br/>      update = optional(string)<br/>    }), {})<br/>  }))</pre> | `{}` | no |
| <a name="input_tags"></a> [tags](#input\_tags) | Tags to apply to the resource groups, and the base of the tags output. | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_arns"></a> [arns](#output\_arns) | Map of resource group name to its ARN. |
| <a name="output_membership_tags"></a> [membership\_tags](#output\_membership\_tags) | Map of resource group name to the one tag that makes a resource a member. Empty for a group with its own tag\_filters, resource\_query or configuration. |
| <a name="output_names"></a> [names](#output\_names) | Map of resource group name to its name. |
| <a name="output_queries"></a> [queries](#output\_queries) | Map of resource group name to the query that decides its members (null for a configuration group). |
| <a name="output_regions"></a> [regions](#output\_regions) | Map of resource group name to the region it is in. |
| <a name="output_resource_groups"></a> [resource\_groups](#output\_resource\_groups) | The full aws\_resourcegroups\_group resources, keyed by name. |
| <a name="output_tags"></a> [tags](#output\_tags) | Map of resource group name to the module's tags plus that group's membership tag. Pass it to the modules that build your resources (tags = module.rg.tags["<group name>"]) and what they create is in the group. |
<!-- END_TF_DOCS -->
