# Content Protection Rules
#
# One resource per entry in var.rules. The JSON body is built in payloads.tf.
#
# Keyed by rule name rather than list index so that inserting or deleting a
# rule in the middle of the list does not shift every resource address after
# it. Renaming a rule does replace it, which is harmless: the sequence is
# rebuilt in the same apply and the configuration version activates as a whole.

resource "akamai_botman_content_protection_rule" "this" {
  for_each = local.rules_by_name

  config_id               = local.config_id
  security_policy_id      = local.policy_id
  content_protection_rule = local.rule_payloads[each.key]
}
