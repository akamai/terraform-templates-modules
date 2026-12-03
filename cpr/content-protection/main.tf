/**
 * # Content Protector (CPR) — Content Protection Rules
 *
 * Adds Akamai Content Protector rules to an **existing** Application Security
 * configuration and security policy. This module does not create the security
 * configuration or the security policy — it looks both up by name, exactly as
 * the `bmp/transactional-endpoint` module does.
 *
 * Use this module when App & API Protector / Bot Manager onboarding has already
 * happened (via the `aap`, `aapasm` or `bmp` templates, or in Control Center)
 * and you now want to layer scraper protection on top.
 *
 * ## What this module does
 *
 * 1. **Looks up** the existing AppSec configuration and security policy by name
 * 2. **Creates one content protection rule per entry** in `var.rules`, translating
 *    the scope and posture inputs into the Content Protector JSON payload
 * 3. **Sets the rule evaluation order** from the order of `var.rules` — order is
 *    functional, with broad rules first and specific rules last (last match wins)
 * 4. **Creates JavaScript injection rules** (optional) for HTML pages that call a
 *    protected AJAX endpoint but are not themselves inside any rule scope
 *
 * ```
 *                     +--------------------------+
 *  config_name ------>|  data.appsec_config      |---> config_id
 *  policy_name ------>|  data.appsec_policy      |---> policy_id
 *                     +--------------------------+
 *                                |
 *           +--------------------+------------------------+
 *           v                    v                        v
 *  content_protection_rule   rule_sequence        javascript_injection_rule
 *  (one per var.rules)       (var.rules order)    (one per enabled entry)
 * ```
 *
 * ## Input model
 *
 * A rule needs three things: what to protect, whether the traffic is HTML or AJAX,
 * and whether to monitor or deny. Everything else in the API payload is filled in
 * by this module.
 *
 * ```hcl
 * default_action = "monitor"
 *
 * rules = [
 *   {
 *     name         = "Product detail pages"
 *     hostnames    = ["www.example.com"]
 *     paths        = ["/product/*"]
 *     request_type = "HTML"
 *   },
 * ]
 * ```
 *
 * `var.rules` is a list, so evaluation order is list order — there is no separate
 * ordering variable to keep in sync. Resources are keyed by rule `name`, so
 * reordering or deleting a rule does not churn unrelated resources.
 *
 * ## Bot score segments
 *
 * Content Protector scores every request against two segments. Per Akamai product
 * guidance only the Aggressive segment is actionable, and the thresholds are fixed:
 *
 * | Segment | Score | Action |
 * |---|---|---|
 * | Strict | 39+ | always `monitor` — the product team has no confidence in acting below the Aggressive threshold |
 * | Aggressive | 69+ | `monitor` or `deny` — the only knob |
 *
 * Both thresholds and the Strict action are set by this module and are deliberately
 * not exposed as variables. Changing them requires a SECESC.
 *
 * `request_type` is required on every rule. Akamai best practice is to declare the
 * expected response body as HTML or AJAX per path; `BOTH` is accepted but is an
 * evasion risk and should only be used when you are certain it is correct.
 *
 * ## Files
 *
 * | File | Purpose |
 * |---|---|
 * | `main.tf` | Data sources: looks up the AppSec config and policy, exposes `config_id` and `policy_id` as locals |
 * | `payloads.tf` | **The only place** the inputs are translated into Content Protector JSON |
 * | `rules.tf` | `akamai_botman_content_protection_rule`, one per `var.rules` entry |
 * | `rule-sequence.tf` | `akamai_botman_content_protection_rule_sequence`, ordered by `var.rules` |
 * | `javascript-injection.tf` | `akamai_botman_content_protection_javascript_injection_rule`, one per enabled entry |
 * | `variables.tf` | All input variables |
 * | `outputs.tf` | Exports `config_id`, `policy_id`, rule IDs and the resolved actions per rule |
 *
 * ## Prerequisites
 *
 * * A Content Protector entitlement on the contract
 * * An existing AppSec security configuration and a security policy inside it
 * * API credentials with read-write access to the Application Security API
 *   (`/appsec`) — Content Protector has no separate API endpoint
 *
 */

data "akamai_appsec_configuration" "config" {
  name = var.config_name
}

data "akamai_appsec_security_policy" "policy" {
  config_id            = data.akamai_appsec_configuration.config.config_id
  security_policy_name = var.policy_name
}

locals {
  config_id = data.akamai_appsec_configuration.config.config_id
  policy_id = data.akamai_appsec_security_policy.policy.security_policy_id
}

# Content protection rules that already exist in the policy.
#
# The rule sequence is policy-global: the API rejects a sequence that does not
# list EVERY rule in the policy, not just the Terraform-managed ones. A policy
# that was started in Control Center before adopting Terraform will therefore
# fail on the sequence unless those rules are carried through.
#
# No depends_on, deliberately - this reads at plan time, before any rule this
# module creates exists, so the "unmanaged" set stays correct on both the first
# run and every run after it.
data "akamai_botman_content_protection_rule" "existing" {
  config_id          = local.config_id
  security_policy_id = local.policy_id
}

locals {
  existing_rules = try(jsondecode(data.akamai_botman_content_protection_rule.existing.json).contentProtectionRules, [])

  # Matched by name, which is what this module uses as its identity.
  managed_rule_names = [for rule in var.rules : rule.name]

  unmanaged_rules = [
    for rule in local.existing_rules : {
      id   = rule.contentProtectionRuleId
      name = rule.contentProtectionRuleName
    }
    if !contains(local.managed_rule_names, rule.contentProtectionRuleName)
  ]
}

# Surfaced as a warning rather than an error: carrying these through keeps the
# apply working, but they are drift and someone should decide to adopt or
# delete them.
check "unmanaged_content_protection_rules" {
  assert {
    condition     = length(local.unmanaged_rules) == 0
    error_message = "This security policy contains content protection rules that are not managed by this module: ${join(", ", [for r in local.unmanaged_rules : "\"${r.name}\""])}. They are kept in the rule sequence ahead of the managed rules, but they are configuration drift - adopt them into `rules` or delete them in Control Center."
  }
}
