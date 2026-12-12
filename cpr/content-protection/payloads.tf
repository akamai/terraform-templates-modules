# =====================================================================
# JSON PAYLOAD TRANSLATION LAYER
#
# The only file that knows the Content Protector JSON field names.
# Everything else in this module - the variables, the resources, the
# outputs, the template that calls it - is independent of the payload shape.
#
# Built against schemas/content-protection-rule.yaml. Required fields:
#   contentProtectionRuleName, requestType, conditions,
#   telemetryTypeStates (requires .standard), traffic
# =====================================================================

locals {
  # ---------------------------------------------------------------
  # Bot score segments
  #
  # Fixed by Akamai product guidance, deliberately not exposed as
  # variables. Only the Aggressive segment is actionable; the product
  # team has no confidence in acting on scores below it, so the Strict
  # action is always monitor. Changing any of this requires a SECESC.
  # ---------------------------------------------------------------
  strict_threshold     = 39
  aggressive_threshold = 69
  strict_action        = "monitor"

  # ---------------------------------------------------------------
  # Rule ordering and addressing
  #
  # var.rules is a list so that evaluation order is just list order.
  # Resources are keyed by name so that inserting or deleting a rule in
  # the middle does not shift every resource address after it.
  # ---------------------------------------------------------------
  rules_by_name = { for rule in var.rules : rule.name => rule }
  rule_order    = [for rule in var.rules : rule.name]

  # JavaScript injection rules have no sequence resource, so only the
  # name-keyed map is needed here.
  js_injection_by_name = {
    for rule in var.javascript_injection_rules : rule.name => rule
    if rule.enabled
  }

  # The Aggressive-segment action per rule: the rule's own `action`, or
  # var.default_action. Uses != null rather than coalesce, which treats ""
  # as empty.
  resolved_actions = {
    for rule in var.rules : rule.name =>
    rule.action != null ? rule.action : var.default_action
  }

  # ---------------------------------------------------------------
  # Scope -> conditions[]
  #
  # Emitted in the order Akamai recommends for edge processing cost,
  # cheapest match first:
  #
  #   1. Request Method   4. File name        7. Request Header
  #   2. Hostname         5. File Extension   8. Cookie
  #   3. Path             6. Query String     9. Regex
  #
  # Conditions are AND-combined, so ordering changes cost, not meaning.
  #
  # One comprehension per type rather than one with conditional fields:
  # each API condition type allows a different, closed set of properties
  # (`additionalProperties: false`), and a single expression emitting all
  # of them would send properties the type does not accept. Terraform
  # cannot express that as a ternary either, since `value` is a string for
  # regexCondition and a list everywhere else.
  # ---------------------------------------------------------------
  derived_conditions = {
    for rule in var.rules : rule.name => concat(
      # 1. Request method
      length(rule.methods) > 0 ? [{
        type          = "requestMethodCondition"
        positiveMatch = true
        value         = rule.methods
      }] : [],

      [for c in rule.conditions : {
        type          = "requestMethodCondition"
        positiveMatch = c.positive_match
        value         = c.values
      } if c.type == "requestMethodCondition"],

      # 2. Hostname - always present, hostnames is required
      [{
        type          = "hostCondition"
        positiveMatch = true
        host          = rule.hostnames
      }],

      [for c in rule.conditions : {
        type          = "hostCondition"
        positiveMatch = c.positive_match
        host          = c.values
      } if c.type == "hostCondition"],

      # 3. Path
      length(rule.paths) > 0 ? [{
        type          = "urlPatternCondition"
        positiveMatch = true
        value         = rule.paths
        valueCase     = false
        valueWildcard = true
      }] : [],

      length(rule.exclude_paths) > 0 ? [{
        type          = "urlPatternCondition"
        positiveMatch = false
        value         = rule.exclude_paths
        valueCase     = false
        valueWildcard = true
      }] : [],

      [for c in rule.conditions : {
        type          = "urlPatternCondition"
        positiveMatch = c.positive_match
        value         = c.values
        valueCase     = c.value_case != null ? c.value_case : false
        valueWildcard = c.value_wildcard != null ? c.value_wildcard : true
      } if c.type == "urlPatternCondition"],

      # 4. File name
      [for c in rule.conditions : {
        type          = "filenameCondition"
        positiveMatch = c.positive_match
        value         = c.values
        valueCase     = c.value_case != null ? c.value_case : false
        valueWildcard = c.value_wildcard != null ? c.value_wildcard : true
      } if c.type == "filenameCondition"],

      # 5. File extension
      length(rule.file_extensions) > 0 ? [{
        type          = "fileExtensionCondition"
        positiveMatch = true
        value         = rule.file_extensions
      }] : [],

      [for c in rule.conditions : {
        type          = "fileExtensionCondition"
        positiveMatch = c.positive_match
        value         = c.values
      } if c.type == "fileExtensionCondition"],

      # 6. Query string
      [for c in rule.conditions : {
        type          = "queryStringCondition"
        positiveMatch = c.positive_match
        name          = c.name
        nameCase      = c.name_case != null ? c.name_case : true
        nameWildcard  = c.name_wildcard != null ? c.name_wildcard : false
        value         = c.values
        valueCase     = c.value_case != null ? c.value_case : true
        valueWildcard = c.value_wildcard != null ? c.value_wildcard : false
      } if c.type == "queryStringCondition"],

      # 7. Request header
      [for c in rule.conditions : {
        type          = "requestHeaderCondition"
        positiveMatch = c.positive_match
        name          = c.names
        nameWildcard  = c.name_wildcard != null ? c.name_wildcard : false
        value         = c.values
        valueCase     = c.value_case != null ? c.value_case : true
        valueWildcard = c.value_wildcard != null ? c.value_wildcard : false
      } if c.type == "requestHeaderCondition"],

      # 8. Cookie
      [for c in rule.conditions : {
        type          = "requestCookieCondition"
        positiveMatch = c.positive_match
        name          = c.name
        nameCase      = c.name_case != null ? c.name_case : true
        nameWildcard  = c.name_wildcard != null ? c.name_wildcard : false
        value         = c.values
        valueCase     = c.value_case != null ? c.value_case : true
        valueWildcard = c.value_wildcard != null ? c.value_wildcard : false
      } if c.type == "requestCookieCondition"],

      # 9. Regex - most expensive, last
      [for c in rule.conditions : {
        type          = "regexCondition"
        positiveMatch = c.positive_match
        name          = c.name
        value         = c.value
        valueCase     = c.value_case != null ? c.value_case : true
      } if c.type == "regexCondition"],
    )
  }

  # ---------------------------------------------------------------
  # traffic[] channels
  #
  # The native SDK channels additionally require `bypassPreSdkVersion`; the
  # API rejects them without it even though the schema marks it optional.
  # standardTelemetry must NOT carry it.
  # ---------------------------------------------------------------
  traffic_channels = {
    for rule in var.rules : rule.name => {
      strictThreshold     = local.strict_threshold
      strictAction        = local.strict_action
      aggressiveThreshold = local.aggressive_threshold
      aggressiveAction    = local.resolved_actions[rule.name]
    }
  }

  native_traffic_channels = {
    for rule in var.rules : rule.name => merge(
      local.traffic_channels[rule.name],
      { bypassPreSdkVersion = rule.bypass_pre_sdk_version },
    )
  }

  # ---------------------------------------------------------------
  # Content protection rule payloads
  #
  # A rule that sets `raw_json` bypasses this translation entirely.
  # Optional API fields are merged in only when set, so the payload stays
  # minimal and matches what Control Center produces.
  # ---------------------------------------------------------------
  rule_payloads = {
    for rule in var.rules : rule.name => rule.raw_json != null ? rule.raw_json : jsonencode(merge(
      {
        contentProtectionRuleName = rule.name
        requestType               = rule.request_type
        conditions                = local.derived_conditions[rule.name]

        # Both channels are always sent: the API rejects a missing `nativeSdk`
        # with "must not be null" even though the schema marks it optional.
        # A channel the rule does not expect is disabled, and `disabledAction`
        # carries the rule's own action so unexpected traffic on it is handled
        # the same way as everything else in the rule.
        #
        # merge() rather than a ternary: Terraform would unify the two object
        # shapes and emit disabledAction = null, which the API also rejects.
        telemetryTypeStates = {
          standard = merge(
            { enabled = rule.protect_web },
            rule.protect_web ? {} : { disabledAction = local.resolved_actions[rule.name] },
          )
          nativeSdk = merge(
            { enabled = rule.protect_mobile },
            rule.protect_mobile ? {} : { disabledAction = local.resolved_actions[rule.name] },
          )
        }

        # Android and iOS go together: the API rejects one without the other.
        traffic = merge(
          rule.protect_web ? { standardTelemetry = local.traffic_channels[rule.name] } : {},
          rule.protect_mobile ? {
            nativeSdkAndroid = local.native_traffic_channels[rule.name]
            nativeSdkIos     = local.native_traffic_channels[rule.name]
          } : {},
        )
      },
      rule.challenge_type != null ? { challengeType = rule.challenge_type } : {},
      rule.challenge_method != null ? { challengeMethod = rule.challenge_method } : {},
      rule.custom_branding_url != null ? { customBrandingUrl = rule.custom_branding_url } : {},

      # The API materialises the AVF flag matching requestType and defaults it
      # to false, so it is always sent. Omitting it produces a permanent diff:
      # the remote rule carries the key, the config does not.
      contains(["HTML", "BOTH"], rule.request_type) ? {
        enableAdvancedValidationForHTML = rule.enable_advanced_validation_html != null ? rule.enable_advanced_validation_html : false
      } : {},
      contains(["AJAX", "BOTH"], rule.request_type) ? {
        enableAdvancedValidationForAJAX = rule.enable_advanced_validation_ajax != null ? rule.enable_advanced_validation_ajax : false
      } : {},
    ))
  }

  # ---------------------------------------------------------------
  # JavaScript injection rule payloads
  # ---------------------------------------------------------------
  js_injection_payloads = {
    for rule in var.javascript_injection_rules : rule.name => rule.raw_json != null ? rule.raw_json : jsonencode({
      contentProtectionJavaScriptInjectionRuleName = rule.name

      conditions = concat(
        [{
          type          = "hostCondition"
          positiveMatch = true
          host          = rule.hostnames
        }],

        length(rule.paths) > 0 ? [{
          type          = "urlPatternCondition"
          positiveMatch = true
          value         = rule.paths
          valueCase     = false
          valueWildcard = true
        }] : [],

        length(rule.exclude_paths) > 0 ? [{
          type          = "urlPatternCondition"
          positiveMatch = false
          value         = rule.exclude_paths
          valueCase     = false
          valueWildcard = true
        }] : [],
      )
    })
    if rule.enabled
  }
}
