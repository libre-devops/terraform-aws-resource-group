# Resource groups keyed by name. In AWS a group does not hold resources: it is a saved query, and
# whatever matches is a member. By default each group lists everything tagged
# <membership_tag_key> = <group name>, so the tags output is what puts a resource in a group. A
# group may instead take its own tag_filters, a whole resource_query, or a service configuration.
locals {
  queries = {
    for name, rg in var.resource_groups : name => (
      rg.resource_query != null ? rg.resource_query :
      length(rg.configuration) > 0 ? null : {
        type = "TAG_FILTERS_1_0"
        query = jsonencode({
          ResourceTypeFilters = rg.resource_type_filters
          TagFilters = [
            for key, values in coalesce(rg.tag_filters, { (var.membership_tag_key) = [name] }) :
            { Key = key, Values = values }
          ]
        })
      }
    )
  }

  # The tag that makes a resource a member, for groups that use the default query.
  membership_tags = {
    for name, rg in var.resource_groups : name => (
      rg.resource_query == null && rg.tag_filters == null && length(rg.configuration) == 0
      ? { (var.membership_tag_key) = name } : {}
    )
  }
}

resource "aws_resourcegroups_group" "this" {
  for_each = var.resource_groups

  region      = var.region
  name        = each.key
  description = each.value.description

  # The group does not carry its own membership tag, so it is never a member of itself.
  tags = merge(var.tags, each.value.tags)

  dynamic "resource_query" {
    for_each = local.queries[each.key] != null ? [local.queries[each.key]] : []

    content {
      type  = resource_query.value.type
      query = resource_query.value.query
    }
  }

  dynamic "configuration" {
    for_each = each.value.configuration

    content {
      type = configuration.value.type

      dynamic "parameters" {
        for_each = configuration.value.parameters

        content {
          name   = parameters.value.name
          values = parameters.value.values
        }
      }
    }
  }

  timeouts {
    create = each.value.timeouts.create
    update = each.value.timeouts.update
  }
}
