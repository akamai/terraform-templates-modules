# Content Protection Rule Sequence
#
# Rule order is functional configuration, not cosmetic. Akamai's Content
# Protector best-practice guidance is to structure rules BROAD at the top and
# SPECIFIC at the bottom, because the last match wins.
#
# The order is simply the order of var.rules. There is no separate ordering
# variable to keep in sync: moving a rule up or down in the tfvars list is the
# whole operation.

#
# The sequence is policy-global: the API rejects it unless it lists every rule
# in the policy. Rules that exist in the policy but are not declared in
# `var.rules` are carried through first, so the rules declared here keep the
# higher precedence (last match wins). `check "unmanaged_content_protection_rules"`
# in main.tf warns when any are present.

resource "akamai_botman_content_protection_rule_sequence" "this" {
  count = length(local.rule_order) > 0 ? 1 : 0

  config_id          = local.config_id
  security_policy_id = local.policy_id

  content_protection_rule_ids = concat(
    [for rule in local.unmanaged_rules : rule.id],
    [for name in local.rule_order : akamai_botman_content_protection_rule.this[name].content_protection_rule_id],
  )

  depends_on = [akamai_botman_content_protection_rule.this]
}
