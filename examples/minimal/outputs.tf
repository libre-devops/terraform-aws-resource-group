output "arns" {
  description = "Map of resource group name to ARN."
  value       = module.rg.arns
}

output "tags" {
  description = "Map of resource group name to the tags that put a resource in it."
  value       = module.rg.tags
}
