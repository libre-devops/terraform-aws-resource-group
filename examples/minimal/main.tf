locals {
  region = lookup(var.regions, var.loc, "eu-west-2")
}

# Minimal call: one resource group, required inputs only. It lists everything in the region tagged
# ResourceGroup = <its name>. The environment comes from the Terraform workspace
# (terraform.workspace), not a variable.
module "rg" {
  source = "../../"

  resource_groups = {
    "rg-${var.short}-${var.loc}-${terraform.workspace}-rg-min" = {}
  }
}
