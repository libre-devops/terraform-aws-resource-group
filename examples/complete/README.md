<!--
  Header for the complete example README. Edit this file, then run `just docs`
  (or ./Sort-LdoTerraform.ps1 -IncludeExamples) to regenerate the section between the markers.
  The example's main.tf is embedded into the README automatically (see .terraform-docs.yml).
-->
<div align="center">
  <a href="https://libredevops.org">
    <picture>
      <source media="(prefers-color-scheme: dark)" srcset="https://libredevops.org/assets/libre-devops-white.png">
      <img alt="Libre DevOps" src="https://libredevops.org/assets/libre-devops-black.png" width="200">
    </picture>
  </a>
</div>

# Complete example

Every kind of membership this module supports: the membership tag, a group's own tag filters, a
whole query and a service configuration, with the tags output passed on to what is built next. The
environment comes from the Terraform workspace (`terraform.workspace`), not a variable. Run it with
`just e2e complete`, which applies the stack then always destroys it.

[![Terraform Registry](https://img.shields.io/badge/registry-libre--devops-7B42BC?logo=terraform&logoColor=white)](https://registry.terraform.io/namespaces/libre-devops)

<!-- BEGIN_TF_DOCS -->
## Example configuration

```hcl
locals {
  region = lookup(var.regions, var.loc, "eu-west-2")

  rg_name       = "rg-${var.short}-${var.loc}-${terraform.workspace}-rg-001"
  rg_cost_name  = "rg-${var.short}-${var.loc}-${terraform.workspace}-rg-002"
  rg_query_name = "rg-${var.short}-${var.loc}-${terraform.workspace}-rg-003"
  rg_pool_name  = "rg-${var.short}-${var.loc}-${terraform.workspace}-rg-004"
  rg_child_name = "rg-${var.short}-${var.loc}-${terraform.workspace}-rg-005"
}

# Tags first, then the resource groups that consume them.
module "tags" {
  source  = "libre-devops/tags/aws"
  version = "~> 6.0"

  environment = "prd"
  cost_centre = "1888/67"
  owner       = "platform@example.com"

  deployed_branch = var.deployed_branch
  deployed_repo   = var.deployed_repo

  additional_tags = {
    Application = "terraform-aws-resource-group"
    ManagedBy   = "Terraform"
  }
}

# Complete call: every kind of membership.
module "rg" {
  source = "../../"

  region = local.region
  tags   = module.tags.tags

  resource_groups = {
    # The default: everything tagged ResourceGroup = <this name>.
    (local.rg_name) = {
      description = "Everything deployed with the tags of this group."
      timeouts    = { create = "5m" }
    }

    # Its own tag filters: every bucket of one cost centre, in two environments.
    (local.rg_cost_name) = {
      description = "Buckets billed to cost centre 1888-67."
      tag_filters = {
        CostCentre  = [module.tags.core_tags["CostCentre"]]
        Environment = [module.tags.environment, "Dev"]
      }
      resource_type_filters = ["AWS::S3::Bucket"]
      tags                  = { Purpose = "Billing view" }
    }

    # A whole tag query, written by hand.
    (local.rg_query_name) = {
      resource_query = {
        query = jsonencode({
          ResourceTypeFilters = ["AWS::EC2::Instance", "AWS::EC2::Volume"]
          TagFilters          = [{ Key = "Owner", Values = [module.tags.core_tags["Owner"]] }]
        })
      }
    }

    # A service configuration: a pool that EC2 fills with Capacity Reservations. It has no query.
    (local.rg_pool_name) = {
      configuration = [
        { type = "AWS::EC2::CapacityReservationPool" },
        {
          type       = "AWS::ResourceGroups::Generic"
          parameters = [{ name = "allowed-resource-types", values = ["AWS::EC2::CapacityReservation"] }]
        },
      ]
    }
  }
}

# What is built with a group's tags carries that group's membership tag. Here it is another
# resource group; in a real stack it is the modules that build your resources.
module "rg_member" {
  source = "../../"

  region = local.region
  tags   = module.rg.tags[local.rg_name]

  resource_groups = {
    (local.rg_child_name) = {
      tag_filters           = { ManagedBy = ["Terraform"] }
      resource_type_filters = ["AWS::SSM::Parameter"]
    }
  }
}
```

## Requirements

| Name | Version |
| ---- | ------- |
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.17.0, < 2.0.0 |
| <a name="requirement_aws"></a> [aws](#requirement\_aws) | >= 6.0.0, < 7.0.0 |

## Providers

No providers.

## Modules

| Name | Source | Version |
| ---- | ------ | ------- |
| <a name="module_rg"></a> [rg](#module\_rg) | ../../ | n/a |
| <a name="module_rg_member"></a> [rg\_member](#module\_rg\_member) | ../../ | n/a |
| <a name="module_tags"></a> [tags](#module\_tags) | libre-devops/tags/aws | ~> 6.0 |

## Resources

No resources.

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_deployed_branch"></a> [deployed\_branch](#input\_deployed\_branch) | Git branch the deployment came from. Auto-filled in CI from TF\_VAR\_deployed\_branch. | `string` | `""` | no |
| <a name="input_deployed_repo"></a> [deployed\_repo](#input\_deployed\_repo) | Repository URL the deployment came from. Auto-filled in CI from TF\_VAR\_deployed\_repo. | `string` | `""` | no |
| <a name="input_loc"></a> [loc](#input\_loc) | Outfix: short AWS region code used in resource names (for example euw2). | `string` | `"euw2"` | no |
| <a name="input_regions"></a> [regions](#input\_regions) | Map of short region codes to AWS region names. | `map(string)` | <pre>{<br/>  "eun1": "eu-north-1",<br/>  "euw1": "eu-west-1",<br/>  "euw2": "eu-west-2",<br/>  "use1": "us-east-1"<br/>}</pre> | no |
| <a name="input_short"></a> [short](#input\_short) | Infix: short product code used in resource names. | `string` | `"ldo"` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_arns"></a> [arns](#output\_arns) | Map of resource group name to ARN. |
| <a name="output_queries"></a> [queries](#output\_queries) | Map of resource group name to its query. |
| <a name="output_tags"></a> [tags](#output\_tags) | Map of resource group name to the tags that put a resource in it. |
<!-- END_TF_DOCS -->
