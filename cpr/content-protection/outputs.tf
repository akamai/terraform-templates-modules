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

# Rules using `raw_json` are excluded rather than reported.
#
# `rule_payloads` sends their JSON verbatim, so `action` and `default_action`
# play no part in what is deployed - reporting a resolved value for them would
# state the opposite of the truth whenever the raw payload denies. A raw
# payload can also carry a different action per telemetry channel, which this
# scalar cannot express.
output "resolved_actions" {
  description = "Effective Aggressive-segment action per typed rule, after applying default_action and any per-rule override. The Strict segment is always monitor. Rules using raw_json are excluded because their actions are defined by the raw payload."
  value = {
    for name, action in local.resolved_actions : name => action
    if local.rules_by_name[name].raw_json == null
  }
}
