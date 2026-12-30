output "arns" {
  description = "Map of resource group name to its ARN."
  value       = { for k, v in aws_resourcegroups_group.this : k => v.arn }
}

output "membership_tags" {
  description = "Map of resource group name to the one tag that makes a resource a member. Empty for a group with its own tag_filters, resource_query or configuration."
  value       = local.membership_tags
}

output "names" {
  description = "Map of resource group name to its name."
  value       = { for k, v in aws_resourcegroups_group.this : k => v.name }
}

output "queries" {
  description = "Map of resource group name to the query that decides its members (null for a configuration group)."
  value       = { for k, v in local.queries : k => try(v.query, null) }
}

output "regions" {
  description = "Map of resource group name to the region it is in."
  value       = { for k, v in aws_resourcegroups_group.this : k => v.region }
}

output "resource_groups" {
  description = "The full aws_resourcegroups_group resources, keyed by name."
  value       = aws_resourcegroups_group.this
}

output "tags" {
  description = "Map of resource group name to the module's tags plus that group's membership tag. Pass it to the modules that build your resources (tags = module.rg.tags[\"<group name>\"]) and what they create is in the group."
  value       = { for k, v in local.membership_tags : k => merge(var.tags, v) }
}
