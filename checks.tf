# check blocks run after every plan and apply and emit a warning (without blocking) when an
# invariant is violated. They are the place to enforce module-wide consistency.

# The module does nothing without at least one resource group.
check "has_resource_groups" {
  assert {
    condition     = length(var.resource_groups) > 0
    error_message = "No resource_groups were supplied, so this module creates nothing."
  }
}

# The tags output overwrites a caller's tag of the same key with the group name, which is easy to
# miss when the same map is reused elsewhere.
check "membership_tag_not_in_tags" {
  assert {
    condition     = !contains(keys(var.tags), var.membership_tag_key)
    error_message = "tags already holds the membership tag key (${var.membership_tag_key}). The tags output replaces its value with each group's name."
  }
}
