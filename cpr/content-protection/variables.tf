# -------------------------------------------------
# Existing AppSec configuration to attach to
# -------------------------------------------------
variable "config_name" {
  description = "Name of the EXISTING security configuration to add content protection rules to. This module does not create it."
  type        = string
}

variable "policy_name" {
  description = "Name of the EXISTING security policy inside the security configuration. This module does not create it."
  type        = string
}

# -------------------------------------------------
# Response action
#
# Content Protector scores every request against two segments. Per Akamai
# product guidance only the Aggressive segment is actionable, and the scoring
# thresholds are fixed:
#
#   Strict      score 39+   always monitor. The product team has no confidence
#                           in acting below the Aggressive threshold.
#   Aggressive  score 69+   monitor or deny. This is the only knob.
#
# Both thresholds are set by this module and are deliberately not exposed.
# Changing them requires a SECESC.
# -------------------------------------------------
variable "default_action" {
  description = "Aggressive-segment action applied to every rule that does not set its own `action`. Either monitor or deny."
  type        = string
  default     = "monitor"

  validation {
    condition     = contains(["monitor", "deny"], var.default_action)
    error_message = "default_action must be either monitor or deny."
  }
}

# -------------------------------------------------
# Content Protection Rules
# -------------------------------------------------
variable "rules" {
  description = <<-EOT
    Content protection rules, in evaluation order.

    Minimum viable rule — everything else is derived:

      {
        name         = "Product detail pages"
        hostnames    = ["www.example.com"]
        paths        = ["/product/*"]
        request_type = "HTML"
      }

    `request_type` is deliberately required. Akamai best practice is to declare
    the expected response body as HTML or AJAX for every path; `BOTH` is
    accepted but is an evasion risk and should only be used when you are
    certain it is correct.

    `name` identifies the rule in Terraform state as well as in Control Center.
    Changing it replaces the rule, which is harmless: the sequence is rebuilt in
    the same apply and the configuration version is activated as a whole.

    Scope fields (all combine with AND):
      hostnames        required, at least one, lowercase
      paths            URL patterns to protect, wildcards allowed
      exclude_paths    carve-outs inside those paths
      methods          HTTP methods, e.g. ["GET"]
      file_extensions  e.g. ["json", "xml"]
      conditions       escape hatch for regex / header / cookie / query-string
                       matching, mirrors the API one-for-one

    Advanced Validation (AVF) is off unless `enable_advanced_validation_html` or
    `_ajax` is set. Do not enable it during initial integration, enable it on
    HTML before AJAX, and never enable it in production without testing every
    URL in scope on Akamai staging first.
  EOT

  type = list(object({
    name = string

    # Required: declare the expected response body. HTML | AJAX | BOTH.
    request_type = string

    # --- Scope: the common five ---
    hostnames       = list(string)
    paths           = optional(list(string), [])
    exclude_paths   = optional(list(string), [])
    methods         = optional(list(string), [])
    file_extensions = optional(list(string), [])

    # --- Scope: escape hatch, 1:1 with the API condition types ---
    #
    #   type                      uses
    #   hostCondition             values
    #   urlPatternCondition       values            (+ value_case, value_wildcard)
    #   requestMethodCondition    values
    #   fileExtensionCondition    values
    #   filenameCondition         values            (+ value_case, value_wildcard)
    #   regexCondition            name, value       name is PATH | FILENAME | HOSTNAME
    #   queryStringCondition      name, values      (+ name_case, name_wildcard, ...)
    #   requestHeaderCondition    names, values     (+ name_wildcard, ...)
    #   requestCookieCondition    name, values      (+ name_case, name_wildcard, ...)
    #
    conditions = optional(list(object({
      type           = string
      positive_match = optional(bool, true)
      name           = optional(string)       # regex | queryString | cookie
      names          = optional(list(string)) # requestHeader
      value          = optional(string)       # regex only
      values         = optional(list(string)) # everything else
      name_case      = optional(bool)
      name_wildcard  = optional(bool)
      value_case     = optional(bool)
      value_wildcard = optional(bool)
    })), [])

    # --- Aggressive-segment action. null -> var.default_action ---
    action = optional(string)

    # --- Advanced Validation (AVF), omitted from the payload when unset ---
    challenge_type                  = optional(string) # TRANSPARENT | DYNAMIC
    challenge_method                = optional(string) # RANDOM | ANY_TILES | MATCHING_TILES | EVEN_OR_ODD_TILES
    custom_branding_url             = optional(string)
    enable_advanced_validation_html = optional(bool)
    enable_advanced_validation_ajax = optional(bool)

    # --- Which telemetry channels you expect on this resource ---
    #
    # Traffic arriving on a channel you have not enabled is treated as
    # unexpected and gets the rule's action. Set protect_web = false for a
    # native-app-only endpoint that no browser should ever call.
    #
    # protect_mobile covers native SDK traffic and requires the Akamai mobile
    # SDK to be integrated in the app. It is a single toggle rather than one
    # per platform: the API requires the Android and iOS traffic channels to
    # be present together, so there is no "Android only" at this level.
    protect_web    = optional(bool, true)
    protect_mobile = optional(bool, false)

    # Bypass evaluation for app versions that predate your mobile SDK
    # integration. Only meaningful when protect_mobile is true.
    bypass_pre_sdk_version = optional(bool, false)

    # --- Ultimate escape hatch: send this JSON verbatim, ignore everything above ---
    raw_json = optional(string)
  }))

  validation {
    condition     = length(var.rules) == length(distinct([for r in var.rules : r.name]))
    error_message = "Rule names must be unique - `name` identifies the rule in Terraform state."
  }

  validation {
    condition     = alltrue([for r in var.rules : length(r.name) >= 1 && length(r.name) <= 100])
    error_message = "Rule `name` must be between 1 and 100 characters."
  }

  validation {
    condition     = alltrue([for r in var.rules : length(r.hostnames) > 0])
    error_message = "Every rule must specify at least one hostname."
  }

  validation {
    condition     = alltrue(flatten([for r in var.rules : [for h in r.hostnames : h == lower(h)]]))
    error_message = "All hostnames must be lowercase."
  }

  validation {
    condition     = alltrue([for r in var.rules : r.action == null || contains(["monitor", "deny"], coalesce(r.action, "monitor"))])
    error_message = "Rule `action` must be either monitor or deny. Only the Aggressive segment is actionable; the Strict segment is always monitor."
  }

  validation {
    condition     = alltrue([for r in var.rules : contains(["BOTH", "AJAX", "HTML"], r.request_type)])
    error_message = "Rule `request_type` must be one of: HTML, AJAX, BOTH. Prefer HTML or AJAX - BOTH is an evasion risk."
  }

  validation {
    condition     = alltrue([for r in var.rules : r.challenge_type == null || contains(["TRANSPARENT", "DYNAMIC"], coalesce(r.challenge_type, "TRANSPARENT"))])
    error_message = "challenge_type must be TRANSPARENT or DYNAMIC."
  }

  validation {
    condition     = alltrue([for r in var.rules : r.challenge_method == null || contains(["RANDOM", "ANY_TILES", "MATCHING_TILES", "EVEN_OR_ODD_TILES"], coalesce(r.challenge_method, "RANDOM"))])
    error_message = "challenge_method must be one of: RANDOM, ANY_TILES, MATCHING_TILES, EVEN_OR_ODD_TILES."
  }

  validation {
    condition = alltrue(flatten([
      for r in var.rules : [
        for c in r.conditions :
        contains([
          "hostCondition", "urlPatternCondition", "requestMethodCondition",
          "fileExtensionCondition", "filenameCondition", "regexCondition",
          "queryStringCondition", "requestHeaderCondition", "requestCookieCondition",
        ], c.type)
      ]
    ]))
    error_message = "Unknown condition `type`. Valid types are hostCondition, urlPatternCondition, requestMethodCondition, fileExtensionCondition, filenameCondition, regexCondition, queryStringCondition, requestHeaderCondition, requestCookieCondition."
  }

  validation {
    condition = alltrue(flatten([
      for r in var.rules : [
        for c in r.conditions :
        c.type != "regexCondition" || (c.value != null && c.name != null && contains(["PATH", "FILENAME", "HOSTNAME"], coalesce(c.name, "PATH")))
      ]
    ]))
    error_message = "A regexCondition requires `value` (the regex) and `name` set to PATH, FILENAME or HOSTNAME."
  }

  validation {
    condition = alltrue(flatten([
      for r in var.rules : [
        for c in r.conditions :
        !contains(["hostCondition", "urlPatternCondition", "requestMethodCondition", "fileExtensionCondition", "filenameCondition"], c.type) || (c.values != null && length(coalesce(c.values, [])) > 0)
      ]
    ]))
    error_message = "This condition type requires a non-empty `values` list."
  }

  validation {
    condition = alltrue(flatten([
      for r in var.rules : [
        for c in r.conditions :
        c.type != "requestHeaderCondition" || (c.names != null && length(coalesce(c.names, [])) > 0)
      ]
    ]))
    error_message = "A requestHeaderCondition requires a non-empty `names` list."
  }

  validation {
    condition = alltrue(flatten([
      for r in var.rules : [
        for c in r.conditions :
        !contains(["queryStringCondition", "requestCookieCondition"], c.type) || c.name != null
      ]
    ]))
    error_message = "A queryStringCondition or requestCookieCondition requires `name`."
  }

  validation {
    condition     = alltrue([for r in var.rules : r.protect_web || r.protect_mobile])
    error_message = "Every rule must expect at least one telemetry channel - set protect_web or protect_mobile."
  }

  # The API only stores the AVF flag matching requestType, so setting the other
  # one would be silently dropped.
  validation {
    condition = alltrue([
      for r in var.rules :
      (r.enable_advanced_validation_html == null || contains(["HTML", "BOTH"], r.request_type)) &&
      (r.enable_advanced_validation_ajax == null || contains(["AJAX", "BOTH"], r.request_type))
    ])
    error_message = "enable_advanced_validation_html requires request_type HTML or BOTH, and enable_advanced_validation_ajax requires request_type AJAX or BOTH."
  }

  # The API rejects catch-all URL patterns: a rule scoped to a whole hostname
  # is expressed by omitting `paths` entirely, leaving only the host condition.
  validation {
    condition = alltrue(flatten([
      for r in var.rules : [
        for p in concat(r.paths, r.exclude_paths) :
        !contains(["/*", "*", "/**", "/*/*"], trimspace(p))
      ]
    ]))
    error_message = "Catch-all URL patterns such as \"/*\" are rejected by the Content Protector API. To protect a whole hostname, omit `paths` entirely - the host condition already scopes the rule."
  }

  validation {
    condition     = alltrue([for r in var.rules : r.raw_json == null || can(jsondecode(r.raw_json))])
    error_message = "When `raw_json` is set it must contain valid JSON."
  }
}

# -------------------------------------------------
# JavaScript Injection Rules
#
# HTML scope rules inject the detection JavaScript automatically. These rules
# are for HTML pages that CALL a protected AJAX endpoint but are not themselves
# in any rule scope - the referrer pages. Injecting there is what the CPR
# best-practice guidance recommends instead of widening an AJAX scope to cover
# HTML that needs no protection.
# -------------------------------------------------
variable "javascript_injection_rules" {
  description = "Content protection JavaScript injection rules, for referrer pages that call a protected AJAX endpoint but are not themselves in a rule scope. Leave empty if every page that needs the detection script is already covered by an HTML rule. Set `enabled = false` to remove a rule while keeping its definition in tfvars."

  type = list(object({
    name          = string
    hostnames     = list(string)
    paths         = optional(list(string), [])
    exclude_paths = optional(list(string), [])
    enabled       = optional(bool, true)
    raw_json      = optional(string)
  }))

  default = []

  validation {
    condition     = length(var.javascript_injection_rules) == length(distinct([for r in var.javascript_injection_rules : r.name]))
    error_message = "JavaScript injection rule names must be unique."
  }

  validation {
    condition     = alltrue([for r in var.javascript_injection_rules : length(r.hostnames) > 0])
    error_message = "Every JavaScript injection rule must specify at least one hostname."
  }

  validation {
    condition     = alltrue(flatten([for r in var.javascript_injection_rules : [for h in r.hostnames : h == lower(h)]]))
    error_message = "All JavaScript injection rule hostnames must be lowercase."
  }

  validation {
    condition     = alltrue([for r in var.javascript_injection_rules : r.raw_json == null || can(jsondecode(r.raw_json))])
    error_message = "When `raw_json` is set it must contain valid JSON."
  }
}
