output "config_id" {
  description = "Security Configuration ID the content protection rules were added to"
  value       = local.config_id
}

output "config_name" {
  description = "Security Configuration name (referencing this output defers by-name lookups until the config is resolved)"
  value       = data.akamai_appsec_configuration.config.name
}

output "security_policy_id" {
  description = "Security Policy ID the content protection rules were added to"
  value       = local.policy_id
}

output "content_protection_rule_ids" {
  description = "Map of rule names to their content protection rule IDs"
  value       = { for key, rule in akamai_botman_content_protection_rule.this : key => rule.content_protection_rule_id }
}

output "javascript_injection_rule_ids" {
  description = "Map of JavaScript injection rule names to their rule IDs"
  value       = { for key, rule in akamai_botman_content_protection_javascript_injection_rule.this : key => rule.content_protection_javascript_injection_rule_id }
}

output "rule_evaluation_order" {
  description = "Rule names in the order they are evaluated"
  value       = local.rule_order
}

output "unmanaged_rules" {
  description = "Content protection rules present in the policy but not declared in `rules`. They are carried through the sequence ahead of the managed rules. Anything listed here is configuration drift."
  value       = local.unmanaged_rules
}

output "resolved_actions" {
  description = "Effective Aggressive-segment action per rule, after applying default_action and any per-rule override. The Strict segment is always monitor."
  value       = local.resolved_actions
}
