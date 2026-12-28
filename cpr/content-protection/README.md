<!-- BEGIN_TF_DOCS -->

# Content Protector (CPR) — Content Protection Rules

Adds Akamai Content Protector rules to an **existing** Application Security
configuration and security policy. This module does not create the security
configuration or the security policy — it looks both up by name, exactly as
the `bmp/transactional-endpoint` module does.

Use this module when App & API Protector / Bot Manager onboarding has already
happened (via the `aap`, `aapasm` or `bmp` templates, or in Control Center)
and you now want to layer scraper protection on top.

## What this module does

1. **Looks up** the existing AppSec configuration and security policy by name
2. **Creates one content protection rule per entry** in `var.rules`, translating
   the scope and posture inputs into the Content Protector JSON payload
3. **Sets the rule evaluation order** from the order of `var.rules` — order is
   functional, with broad rules first and specific rules last (last match wins)
4. **Creates JavaScript injection rules** (optional) for HTML pages that call a
   protected AJAX endpoint but are not themselves inside any rule scope

```
                    +--------------------------+
 config_name ------>|  data.appsec_config      |---> config_id
 policy_name ------>|  data.appsec_policy      |---> policy_id
                    +--------------------------+
                               |
          +--------------------+------------------------+
          v                    v                        v
 content_protection_rule   rule_sequence        javascript_injection_rule
 (one per var.rules)       (var.rules order)    (one per enabled entry)
```

## Input model

A rule needs three things: what to protect, whether the traffic is HTML or AJAX,
and whether to monitor or deny. Everything else in the API payload is filled in
by this module.

```hcl
default_action = "monitor"

rules = [
  {
    name         = "Product detail pages"
    hostnames    = ["www.example.com"]
    paths        = ["/product/*"]
    request_type = "HTML"
  },
]
```

`var.rules` is a list, so evaluation order is list order — there is no separate
ordering variable to keep in sync. Resources are keyed by rule `name`, so
reordering or deleting a rule does not churn unrelated resources.

## Bot score segments

Content Protector scores every request against two segments. Per Akamai product
guidance only the Aggressive segment is actionable, and the thresholds are fixed:

| Segment | Score | Action |
|---|---|---|
| Strict | 39+ | always `monitor` — the product team has no confidence in acting below the Aggressive threshold |
| Aggressive | 69+ | `monitor` or `deny` — the only knob |

Both thresholds and the Strict action are set by this module and are deliberately
not exposed as variables. Changing them requires a SECESC.

`request_type` is required on every rule. Akamai best practice is to declare the
expected response body as HTML or AJAX per path; `BOTH` is accepted but is an
evasion risk and should only be used when you are certain it is correct.

## Files

| File | Purpose |
|---|---|
| `main.tf` | Data sources: looks up the AppSec config and policy, exposes `config_id` and `policy_id` as locals |
| `payloads.tf` | **The only place** the inputs are translated into Content Protector JSON |
| `rules.tf` | `akamai_botman_content_protection_rule`, one per `var.rules` entry |
| `rule-sequence.tf` | `akamai_botman_content_protection_rule_sequence`, ordered by `var.rules` |
| `javascript-injection.tf` | `akamai_botman_content_protection_javascript_injection_rule`, one per enabled entry |
| `variables.tf` | All input variables |
| `outputs.tf` | Exports `config_id`, `policy_id`, rule IDs and the resolved actions per rule |

## Prerequisites

* A Content Protector entitlement on the contract
* An existing AppSec security configuration and a security policy inside it
* API credentials with read-write access to the Application Security API
  (`/appsec`) — Content Protector has no separate API endpoint

# Usage
Basic usage of this module is as follows:

```hcl
module "example" {
  	 source  = "<module-location>"
  
	 # Required variables
  	 config_name  = <string>
  	 policy_name  = <string>
  	 rules  = <list(object({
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
  }))>
  
	 # Optional variables
  	 default_action  = <string> | default: "monitor"
  	 javascript_injection_rules  = <list(object({
    name          = string
    hostnames     = list(string)
    paths         = optional(list(string), [])
    exclude_paths = optional(list(string), [])
    enabled       = optional(bool, true)
    raw_json      = optional(string)
  }))> | default: []
}
 ```

## Requirements

| Name | Version |
|------|---------|
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.9.0 |
| <a name="requirement_akamai"></a> [akamai](#requirement\_akamai) | ~> 12.1 |

## Resources

| Name | Type |
|------|------|
| [akamai_botman_content_protection_javascript_injection_rule.this](https://registry.terraform.io/providers/akamai/akamai/latest/docs/resources/botman_content_protection_javascript_injection_rule) | resource |
| [akamai_botman_content_protection_rule.this](https://registry.terraform.io/providers/akamai/akamai/latest/docs/resources/botman_content_protection_rule) | resource |
| [akamai_botman_content_protection_rule_sequence.this](https://registry.terraform.io/providers/akamai/akamai/latest/docs/resources/botman_content_protection_rule_sequence) | resource |
| [akamai_appsec_configuration.config](https://registry.terraform.io/providers/akamai/akamai/latest/docs/data-sources/appsec_configuration) | data source |
| [akamai_appsec_security_policy.policy](https://registry.terraform.io/providers/akamai/akamai/latest/docs/data-sources/appsec_security_policy) | data source |
| [akamai_botman_content_protection_rule.existing](https://registry.terraform.io/providers/akamai/akamai/latest/docs/data-sources/botman_content_protection_rule) | data source |

## Modules

No modules.

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| <a name="input_config_name"></a> [config\_name](#input\_config\_name) | Name of the EXISTING security configuration to add content protection rules to. This module does not create it. | `string` | n/a | yes |
| <a name="input_policy_name"></a> [policy\_name](#input\_policy\_name) | Name of the EXISTING security policy inside the security configuration. This module does not create it. | `string` | n/a | yes |
| <a name="input_rules"></a> [rules](#input\_rules) | Content protection rules, in evaluation order.<br/><br/>Minimum viable rule — everything else is derived:<br/><br/>  {<br/>    name         = "Product detail pages"<br/>    hostnames    = ["www.example.com"]<br/>    paths        = ["/product/*"]<br/>    request\_type = "HTML"<br/>  }<br/><br/>`request_type` is deliberately required. Akamai best practice is to declare<br/>the expected response body as HTML or AJAX for every path; `BOTH` is<br/>accepted but is an evasion risk and should only be used when you are<br/>certain it is correct.<br/><br/>`name` identifies the rule in Terraform state as well as in Control Center.<br/>Changing it replaces the rule, which is harmless: the sequence is rebuilt in<br/>the same apply and the configuration version is activated as a whole.<br/><br/>Scope fields (all combine with AND):<br/>  hostnames        required, at least one, lowercase<br/>  paths            URL patterns to protect, wildcards allowed<br/>  exclude\_paths    carve-outs inside those paths<br/>  methods          HTTP methods, e.g. ["GET"]<br/>  file\_extensions  e.g. ["json", "xml"]<br/>  conditions       escape hatch for regex / header / cookie / query-string<br/>                   matching, mirrors the API one-for-one<br/><br/>Advanced Validation (AVF) is off unless `enable_advanced_validation_html` or<br/>`_ajax` is set. Do not enable it during initial integration, enable it on<br/>HTML before AJAX, and never enable it in production without testing every<br/>URL in scope on Akamai staging first. | <pre>list(object({<br/>    name = string<br/><br/>    # Required: declare the expected response body. HTML | AJAX | BOTH.<br/>    request_type = string<br/><br/>    # --- Scope: the common five ---<br/>    hostnames       = list(string)<br/>    paths           = optional(list(string), [])<br/>    exclude_paths   = optional(list(string), [])<br/>    methods         = optional(list(string), [])<br/>    file_extensions = optional(list(string), [])<br/><br/>    # --- Scope: escape hatch, 1:1 with the API condition types ---<br/>    #<br/>    #   type                      uses<br/>    #   hostCondition             values<br/>    #   urlPatternCondition       values            (+ value_case, value_wildcard)<br/>    #   requestMethodCondition    values<br/>    #   fileExtensionCondition    values<br/>    #   filenameCondition         values            (+ value_case, value_wildcard)<br/>    #   regexCondition            name, value       name is PATH | FILENAME | HOSTNAME<br/>    #   queryStringCondition      name, values      (+ name_case, name_wildcard, ...)<br/>    #   requestHeaderCondition    names, values     (+ name_wildcard, ...)<br/>    #   requestCookieCondition    name, values      (+ name_case, name_wildcard, ...)<br/>    #<br/>    conditions = optional(list(object({<br/>      type           = string<br/>      positive_match = optional(bool, true)<br/>      name           = optional(string)       # regex | queryString | cookie<br/>      names          = optional(list(string)) # requestHeader<br/>      value          = optional(string)       # regex only<br/>      values         = optional(list(string)) # everything else<br/>      name_case      = optional(bool)<br/>      name_wildcard  = optional(bool)<br/>      value_case     = optional(bool)<br/>      value_wildcard = optional(bool)<br/>    })), [])<br/><br/>    # --- Aggressive-segment action. null -> var.default_action ---<br/>    action = optional(string)<br/><br/>    # --- Advanced Validation (AVF), omitted from the payload when unset ---<br/>    challenge_type                  = optional(string) # TRANSPARENT | DYNAMIC<br/>    challenge_method                = optional(string) # RANDOM | ANY_TILES | MATCHING_TILES | EVEN_OR_ODD_TILES<br/>    custom_branding_url             = optional(string)<br/>    enable_advanced_validation_html = optional(bool)<br/>    enable_advanced_validation_ajax = optional(bool)<br/><br/>    # --- Which telemetry channels you expect on this resource ---<br/>    #<br/>    # Traffic arriving on a channel you have not enabled is treated as<br/>    # unexpected and gets the rule's action. Set protect_web = false for a<br/>    # native-app-only endpoint that no browser should ever call.<br/>    #<br/>    # protect_mobile covers native SDK traffic and requires the Akamai mobile<br/>    # SDK to be integrated in the app. It is a single toggle rather than one<br/>    # per platform: the API requires the Android and iOS traffic channels to<br/>    # be present together, so there is no "Android only" at this level.<br/>    protect_web    = optional(bool, true)<br/>    protect_mobile = optional(bool, false)<br/><br/>    # Bypass evaluation for app versions that predate your mobile SDK<br/>    # integration. Only meaningful when protect_mobile is true.<br/>    bypass_pre_sdk_version = optional(bool, false)<br/><br/>    # --- Ultimate escape hatch: send this JSON verbatim, ignore everything above ---<br/>    raw_json = optional(string)<br/>  }))</pre> | n/a | yes |
| <a name="input_default_action"></a> [default\_action](#input\_default\_action) | Aggressive-segment action applied to every rule that does not set its own `action`. Either monitor or deny. | `string` | `"monitor"` | no |
| <a name="input_javascript_injection_rules"></a> [javascript\_injection\_rules](#input\_javascript\_injection\_rules) | Content protection JavaScript injection rules, for referrer pages that call a protected AJAX endpoint but are not themselves in a rule scope. Leave empty if every page that needs the detection script is already covered by an HTML rule. Set `enabled = false` to remove a rule while keeping its definition in tfvars. | <pre>list(object({<br/>    name          = string<br/>    hostnames     = list(string)<br/>    paths         = optional(list(string), [])<br/>    exclude_paths = optional(list(string), [])<br/>    enabled       = optional(bool, true)<br/>    raw_json      = optional(string)<br/>  }))</pre> | `[]` | no |

## Outputs

| Name | Description |
|------|-------------|
| <a name="output_config_id"></a> [config\_id](#output\_config\_id) | Security Configuration ID the content protection rules were added to |
| <a name="output_config_name"></a> [config\_name](#output\_config\_name) | Security Configuration name (referencing this output defers by-name lookups until the config is resolved) |
| <a name="output_content_protection_rule_ids"></a> [content\_protection\_rule\_ids](#output\_content\_protection\_rule\_ids) | Map of rule names to their content protection rule IDs |
| <a name="output_javascript_injection_rule_ids"></a> [javascript\_injection\_rule\_ids](#output\_javascript\_injection\_rule\_ids) | Map of JavaScript injection rule names to their rule IDs |
| <a name="output_resolved_actions"></a> [resolved\_actions](#output\_resolved\_actions) | Effective Aggressive-segment action per typed rule, after applying default\_action and any per-rule override. The Strict segment is always monitor. Rules using raw\_json are excluded because their actions are defined by the raw payload. |
| <a name="output_rule_evaluation_order"></a> [rule\_evaluation\_order](#output\_rule\_evaluation\_order) | Rule names in the order they are evaluated |
| <a name="output_security_policy_id"></a> [security\_policy\_id](#output\_security\_policy\_id) | Security Policy ID the content protection rules were added to |
| <a name="output_unmanaged_rules"></a> [unmanaged\_rules](#output\_unmanaged\_rules) | Content protection rules present in the policy but not declared in `rules`. They are carried through the sequence ahead of the managed rules. Anything listed here is configuration drift. |
<!-- END_TF_DOCS -->