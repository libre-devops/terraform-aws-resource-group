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
