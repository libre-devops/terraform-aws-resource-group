output "arns" {
  description = "Map of resource group name to ARN."
  value       = module.rg.arns
}

output "queries" {
  description = "Map of resource group name to its query."
  value       = module.rg.queries
}

output "tags" {
  description = "Map of resource group name to the tags that put a resource in it."
  value       = module.rg.tags
}
