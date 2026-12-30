# Plan-time tests for the module. The aws provider is mocked, so no credentials and no cloud calls
# are needed:
#   terraform init -backend=false && terraform test

mock_provider "aws" {}

variables {
  resource_groups = {
    "rg-ldo-euw2-tst-001" = {}
  }
  tags = { Environment = "Tst", Owner = "platform@example.com" }
}

run "lists_what_carries_the_membership_tag" {
  command = plan

  assert {
    condition     = aws_resourcegroups_group.this["rg-ldo-euw2-tst-001"].resource_query[0].type == "TAG_FILTERS_1_0"
    error_message = "The default query should be a tag query."
  }

  assert {
    condition = jsondecode(aws_resourcegroups_group.this["rg-ldo-euw2-tst-001"].resource_query[0].query) == {
      ResourceTypeFilters = ["AWS::AllSupported"]
      TagFilters          = [{ Key = "ResourceGroup", Values = ["rg-ldo-euw2-tst-001"] }]
    }
    error_message = "The default query should list every supported resource tagged ResourceGroup = <group name>."
  }
}

run "hands_out_tags_that_put_a_resource_in_the_group" {
  command = plan

  assert {
    condition = output.tags["rg-ldo-euw2-tst-001"] == tomap({
      Environment   = "Tst"
      Owner         = "platform@example.com"
      ResourceGroup = "rg-ldo-euw2-tst-001"
    })
    error_message = "The tags output should be the module's tags plus the membership tag."
  }

  assert {
    condition     = output.membership_tags["rg-ldo-euw2-tst-001"] == tomap({ ResourceGroup = "rg-ldo-euw2-tst-001" })
    error_message = "membership_tags should hold the one tag that makes a resource a member."
  }
}

run "does_not_make_the_group_a_member_of_itself" {
  command = plan

  assert {
    condition     = !contains(keys(aws_resourcegroups_group.this["rg-ldo-euw2-tst-001"].tags), "ResourceGroup")
    error_message = "The group itself should not carry its membership tag."
  }

  assert {
    condition     = aws_resourcegroups_group.this["rg-ldo-euw2-tst-001"].tags["Owner"] == "platform@example.com"
    error_message = "The group should carry the module's tags."
  }
}

run "takes_another_membership_tag_key" {
  command = plan

  variables {
    membership_tag_key = "Workload"
  }

  assert {
    condition     = jsondecode(aws_resourcegroups_group.this["rg-ldo-euw2-tst-001"].resource_query[0].query).TagFilters[0].Key == "Workload"
    error_message = "The query should use the membership tag key given."
  }

  assert {
    condition     = output.tags["rg-ldo-euw2-tst-001"]["Workload"] == "rg-ldo-euw2-tst-001"
    error_message = "The tags output should use the membership tag key given."
  }
}

run "takes_its_own_tag_filters" {
  command = plan

  variables {
    resource_groups = {
      "rg-ldo-euw2-tst-002" = {
        tag_filters           = { CostCentre = ["1888/67"], Environment = ["Tst", "Dev"] }
        resource_type_filters = ["AWS::S3::Bucket"]
        tags                  = { Purpose = "billing view" }
      }
    }
  }

  assert {
    condition = jsondecode(aws_resourcegroups_group.this["rg-ldo-euw2-tst-002"].resource_query[0].query) == {
      ResourceTypeFilters = ["AWS::S3::Bucket"]
      TagFilters = [
        { Key = "CostCentre", Values = ["1888/67"] },
        { Key = "Environment", Values = ["Tst", "Dev"] },
      ]
    }
    error_message = "tag_filters and resource_type_filters should make the query."
  }

  assert {
    condition     = length(output.membership_tags["rg-ldo-euw2-tst-002"]) == 0 && !contains(keys(output.tags["rg-ldo-euw2-tst-002"]), "ResourceGroup")
    error_message = "A group with its own tag_filters has no membership tag to hand out."
  }

  assert {
    condition     = aws_resourcegroups_group.this["rg-ldo-euw2-tst-002"].tags["Purpose"] == "billing view"
    error_message = "A group's own tags should be added to the module's tags."
  }
}

run "takes_a_whole_query" {
  command = plan

  variables {
    resource_groups = {
      "rg-ldo-euw2-tst-003" = {
        resource_query = {
          query = "{\"ResourceTypeFilters\":[\"AWS::EC2::Instance\"],\"TagFilters\":[{\"Key\":\"Stage\",\"Values\":[\"Test\"]}]}"
        }
      }
    }
  }

  assert {
    condition     = aws_resourcegroups_group.this["rg-ldo-euw2-tst-003"].resource_query[0].type == "TAG_FILTERS_1_0"
    error_message = "resource_query.type should default to TAG_FILTERS_1_0."
  }

  assert {
    condition     = jsondecode(aws_resourcegroups_group.this["rg-ldo-euw2-tst-003"].resource_query[0].query).TagFilters[0].Key == "Stage"
    error_message = "resource_query.query should pass through as given."
  }

  assert {
    condition     = length(output.membership_tags["rg-ldo-euw2-tst-003"]) == 0
    error_message = "A group with its own resource_query has no membership tag to hand out."
  }
}

run "a_configuration_group_has_no_query" {
  command = plan

  variables {
    resource_groups = {
      "rg-ldo-euw2-tst-004" = {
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

  assert {
    condition     = length(aws_resourcegroups_group.this["rg-ldo-euw2-tst-004"].resource_query) == 0
    error_message = "A configuration group should have no resource_query."
  }

  assert {
    condition     = length(aws_resourcegroups_group.this["rg-ldo-euw2-tst-004"].configuration) == 2
    error_message = "Each configuration entry should become a configuration block."
  }

  assert {
    condition     = output.queries["rg-ldo-euw2-tst-004"] == null
    error_message = "The queries output should be null for a configuration group."
  }
}

run "creates_the_group_in_the_region_given" {
  command = plan

  variables {
    region = "eu-north-1"
  }

  assert {
    condition     = aws_resourcegroups_group.this["rg-ldo-euw2-tst-001"].region == "eu-north-1"
    error_message = "region should reach the resource."
  }
}

run "refuses_a_name_aws_keeps_for_itself" {
  command = plan

  variables {
    resource_groups = { "AWS-platform" = {} }
  }

  expect_failures = [var.resource_groups]
}

run "refuses_a_name_with_a_space" {
  command = plan

  variables {
    resource_groups = { "rg ldo" = {} }
  }

  expect_failures = [var.resource_groups]
}

run "refuses_two_kinds_of_membership" {
  command = plan

  variables {
    resource_groups = {
      "rg-ldo-euw2-tst-005" = {
        tag_filters    = { Owner = ["platform@example.com"] }
        resource_query = { query = "{}" }
      }
    }
  }

  expect_failures = [var.resource_groups]
}

run "refuses_a_query_that_is_not_json" {
  command = plan

  variables {
    resource_groups = {
      "rg-ldo-euw2-tst-006" = { resource_query = { query = "Owner = platform" } }
    }
  }

  expect_failures = [var.resource_groups]
}

# The aws provider takes tag queries only, so a CloudFormation stack query is refused at plan.
run "refuses_a_query_type_the_provider_does_not_take" {
  command = plan

  variables {
    resource_groups = {
      "rg-ldo-euw2-tst-007" = { resource_query = { query = "{}", type = "CLOUDFORMATION_STACK_1_0" } }
    }
  }

  expect_failures = [var.resource_groups]
}

run "warns_when_tags_already_hold_the_membership_key" {
  command = plan

  variables {
    tags = { ResourceGroup = "something-else" }
  }

  expect_failures = [check.membership_tag_not_in_tags]
}

run "refuses_a_description_aws_does_not_take" {
  command = plan

  variables {
    resource_groups = {
      "rg-ldo-euw2-tst-001" = { description = "Everything deployed with this group's tags, in one place." }
    }
  }

  expect_failures = [var.resource_groups]
}

run "takes_a_description_aws_takes" {
  command = plan

  variables {
    resource_groups = {
      "rg-ldo-euw2-tst-001" = { description = "Everything of app_1 in eu-west-2. Version 1.0" }
    }
  }

  assert {
    condition     = aws_resourcegroups_group.this["rg-ldo-euw2-tst-001"].description == "Everything of app_1 in eu-west-2. Version 1.0"
    error_message = "A description of letters, digits, spaces, underscores, dots and hyphens should reach the group."
  }
}

run "refuses_a_description_that_is_too_long" {
  command = plan

  variables {
    resource_groups = {
      "rg-ldo-euw2-tst-001" = { description = join("", [for i in range(103) : "aaaaaaaaaa"]) }
    }
  }

  expect_failures = [var.resource_groups]
}
