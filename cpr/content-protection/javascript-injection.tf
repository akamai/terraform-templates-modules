# Content Protection JavaScript Injection Rules
#
# Content Protector injects its detection JavaScript into all HTML covered by a
# rule scope. A scope limited to AJAX endpoints therefore misses the HTML pages
# that call them, which costs detection accuracy and causes false positives.
#
# Rather than widening a rule scope to cover HTML that does not itself need
# protection, inject the JavaScript into that calling HTML here.
#
# Note: the provider marks content_protection_javascript_injection_rule_id as
# computed, so it is not set here - the techdocs example that passes it is
# inconsistent with the provider schema.

resource "akamai_botman_content_protection_javascript_injection_rule" "this" {
  for_each = local.js_injection_by_name

  config_id                                    = local.config_id
  security_policy_id                           = local.policy_id
  content_protection_javascript_injection_rule = local.js_injection_payloads[each.key]

  depends_on = [akamai_botman_content_protection_rule.this]
}
