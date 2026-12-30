variable "membership_tag_key" {
  description = "Key of the tag that makes a resource a member of a group. A group with no query of its own lists everything tagged <membership_tag_key> = <group name>."
  type        = string
  default     = "ResourceGroup"
  nullable    = false

  validation {
    condition     = can(regex("^[\\p{L}\\p{Z}\\p{N}_.:/=+\\-@]{1,128}$", var.membership_tag_key)) && !startswith(lower(var.membership_tag_key), "aws:")
    error_message = "membership_tag_key must be a tag key AWS accepts: 1 to 128 letters, digits, spaces and _ . : / = + - @, not starting with aws:."
  }
}

variable "region" {
  description = "Region to create the groups in. Unset means the provider's region. A group lists resources of its own region only."
  type        = string
  default     = null
}

variable "resource_groups" {
  description = <<-EOT
    Resource groups to create, keyed by group name. A group is a saved query: it holds nothing, and
    deleting it deletes no resources.

    With nothing else set, a group lists every supported resource tagged
    <membership_tag_key> = <group name>. Pass the module's tags output for that group to the modules
    that build your resources (tags = module.rg.tags["<group name>"]) and what they create is in
    the group.

    Set one of these for a different membership:
    - tag_filters: tag keys with the values to match, in place of the membership tag. A resource
      must match every key. An empty list of values matches any value of that key.
    - resource_query: a whole tag query as a JSON string, when tag_filters and
      resource_type_filters cannot say it. type takes TAG_FILTERS_1_0, the only one the provider
      accepts.
    - configuration: a service configuration (for example AWS::EC2::CapacityReservationPool), for a
      group whose members a service manages. Such a group has no query.

    resource_type_filters narrows the default and tag_filters queries to resource types (for example
    AWS::S3::Bucket); the default is AWS::AllSupported. tags are added to the module's tags on the
    group itself. timeouts sets the create and update timeouts; each key left unset uses the
    provider's default.

    description takes letters, digits, spaces, underscores, dots and hyphens only, up to 1024
    characters: AWS refuses anything else, a comma or an apostrophe included, when the group is
    created.
  EOT
  type = map(object({
    description           = optional(string)
    tag_filters           = optional(map(list(string)))
    resource_type_filters = optional(list(string), ["AWS::AllSupported"])

    resource_query = optional(object({
      query = string
      type  = optional(string, "TAG_FILTERS_1_0")
    }))

    configuration = optional(list(object({
      type = string
      parameters = optional(list(object({
        name   = string
        values = list(string)
      })), [])
    })), [])

    tags = optional(map(string), {})

    timeouts = optional(object({
      create = optional(string)
      update = optional(string)
    }), {})
  }))
  default  = {}
  nullable = false

  # AWS checks this only when the group is created, so it is checked here at plan.
  validation {
    condition     = alltrue([for g in values(var.resource_groups) : g.description == null ? true : length(g.description) <= 1024 && can(regex("^[\\sa-zA-Z0-9_.-]*$", g.description))])
    error_message = "A group's description takes letters, digits, spaces, underscores, dots and hyphens only, up to 1024 characters. AWS refuses anything else, such as a comma, an apostrophe or a slash."
  }

  validation {
    condition     = alltrue([for name in keys(var.resource_groups) : can(regex("^[a-zA-Z0-9_.-]{1,300}$", name))])
    error_message = "Each resource group name must be 1 to 300 letters, digits, hyphens, underscores and periods."
  }

  validation {
    condition     = alltrue([for name in keys(var.resource_groups) : !startswith(lower(name), "aws")])
    error_message = "A resource group name must not start with aws in any case: AWS keeps those names for itself."
  }

  validation {
    condition = alltrue([
      for rg in values(var.resource_groups) :
      length([for set in [rg.tag_filters != null, rg.resource_query != null, length(rg.configuration) > 0] : set if set]) <= 1
    ])
    error_message = "Set at most one of tag_filters, resource_query and configuration on a resource group."
  }

  validation {
    condition = alltrue([
      for rg in values(var.resource_groups) :
      rg.resource_query == null ? true : rg.resource_query.type == "TAG_FILTERS_1_0"
    ])
    error_message = "resource_query.type must be TAG_FILTERS_1_0, the only type the aws provider accepts."
  }

  validation {
    condition = alltrue([
      for rg in values(var.resource_groups) :
      rg.resource_query == null ? true : can(jsondecode(rg.resource_query.query))
    ])
    error_message = "resource_query.query must be a JSON string (use jsonencode)."
  }

  validation {
    condition     = alltrue([for rg in values(var.resource_groups) : length(rg.resource_type_filters) > 0])
    error_message = "resource_type_filters must name at least one resource type; AWS::AllSupported means all of them."
  }
}

variable "tags" {
  description = "Tags to apply to the resource groups, and the base of the tags output."
  type        = map(string)
  default     = {}
  nullable    = false
}
