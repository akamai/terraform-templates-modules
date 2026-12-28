# Modules to configure Content Protector (CPR)

The Terraform modules in this directory add Akamai **Content Protector** scraper
protection to an **existing** Application Security configuration, following
Akamai Professional Services best practices.

Unlike the `aap` and `aap-asm` families, these modules do **not** create the
security configuration or the security policy. They look both up by name, the
same way the `bmp` modules do, so Content Protector can be layered onto an
account that has already been onboarded to App & API Protector or Bot Manager.

## Modules

| Module | Cardinality | Purpose |
|--------|-------------|---------|
| **content-protection** | Once | Look up the config and policy, create content protection rules, set their evaluation order, and create JavaScript injection rules |
| **activate-security** | Once | Activate the security configuration on the staging and production networks |

## Architecture

```
          existing security configuration + policy (looked up by name)
                                 │
                                 ▼
                       content-protection
                       ├── content protection rules   (for_each var.rules)
                       ├── rule sequence              (order of var.rules)
                       └── JS injection rules         (for_each, optional)
                                 │
                                 ▼
                         activate-security
                         ├── STAGING activation
                         └── PRODUCTION activation
```

## Rule input model

A rule needs three things: **what to protect**, **whether the traffic is HTML or
AJAX**, and **whether to monitor or deny**. Everything else in the Content
Protector API payload — telemetry states, scoring thresholds, condition
boilerplate — is filled in by the module.

```hcl
default_action = "monitor"

rules = [
  {
    name         = "Search autocomplete API"
    hostnames    = ["www.example.com"]
    paths        = ["/api/search/*"]
    request_type = "AJAX"
  },
  {
    name         = "Product detail pages"
    hostnames    = ["www.example.com"]
    paths        = ["/product/*", "/p/*"]
    request_type = "HTML"
    action       = "deny"
  },
]
```

`rules` is a **list**, so evaluation order is list order. Reordering is moving
an entry; there is no separate ordering variable to keep in sync. Resources are
keyed by rule `name`, so inserting or deleting a rule in the middle does not
churn the ones around it.

Per Akamai best practice, structure rules **broad at the top and specific at the
bottom** — the last match wins.

### Bot score segments

Content Protector scores every request against two segments. Per Akamai product
guidance only the Aggressive segment is actionable, and the thresholds are fixed:

| Segment | Score | Action |
|---|---|---|
| Strict | 39+ | always `monitor` — the product team has no confidence in acting below the Aggressive threshold |
| Aggressive | 69+ | `monitor` or `deny` — the only knob |

Both thresholds and the Strict action are set by the module and are deliberately
**not** exposed as variables. Changing them requires a SECESC.

`default_action` applies to every rule; a rule's own `action` overrides it. Start
on monitor, review what Content Protector classifies, then move to deny.

### request_type is required

Akamai best practice is to declare the expected response body as `HTML` or
`AJAX` for every path. `BOTH` is accepted but is an evasion risk — if you are
not certain `BOTH` is correct, it is the wrong answer. There is deliberately no
default.

### Telemetry channels

`protect_web` (default `true`) and `protect_mobile` (default `false`) declare which
traffic you expect on a rule. Traffic arriving on a channel you have not enabled is
unexpected and gets the rule's action.

```hcl
{
  name           = "Mobile app catalogue API"
  hostnames      = ["www.example.com"]
  paths          = ["/mobile/v1/catalogue/*"]
  request_type   = "AJAX"
  protect_web    = false   # no browser should call this
  protect_mobile = true    # requires the Akamai mobile SDK in the app
}
```

`protect_mobile` is one toggle rather than one per platform: the API requires the
Android and iOS traffic channels to be present together, so there is no "Android only"
at this level. `bypass_pre_sdk_version` skips evaluation for app versions released
before your SDK integration, which is useful during a staged rollout.

### Advanced Validation (AVF)

Off unless `enable_advanced_validation_html` or `_ajax` is set on a rule. Do not
enable it during initial integration, enable it on HTML before AJAX, and never
enable it in production without testing every URL in scope on Akamai staging
first.

### Scope

`hostnames` is required. `paths`, `exclude_paths`, `methods` and
`file_extensions` cover the common cases and are ANDed together.

For regex, header, cookie or query-string matching, each rule takes an optional
`conditions` list that mirrors the API's condition types one for one:

```hcl
conditions = [
  { type = "regexCondition",         name = "PATH", value = "^/p/[0-9]+$" },
  { type = "requestHeaderCondition", names = ["X-Api-Client"], values = ["mobile-app"] },
]
```

All nine API condition types are supported: `hostCondition`,
`urlPatternCondition`, `requestMethodCondition`, `fileExtensionCondition`,
`filenameCondition`, `regexCondition`, `queryStringCondition`,
`requestHeaderCondition`, `requestCookieCondition`.

Conditions are emitted in Akamai's recommended least-to-most expensive order for
edge processing — request method, hostname, path, filename, file extension,
query string, request header, cookie, regex — regardless of the order they are
written in tfvars. Conditions are AND-combined, so ordering affects cost, not
meaning.

## Prerequisites on the security configuration

Content Protector best practice requires these before the rules will behave:

* **Bot Identification (BID)** enabled, at minimum in monitor mode. If BID is in
  deny mode and denies a request, CPR will not process it.
* **Interstitial Challenge disabled** on all paths — CPR is the more effective
  scraper solution.
* Scope the **whole site**, not a single API path, and only for scrapable
  content: HTML source, or the AJAX request returning the same data.
* Do not add AJAX paths where the application does not send cookies. The
  resulting false positives cannot be tuned away — fix the application first.

## Payload translation

All translation from the Terraform inputs into the API JSON is isolated in
[`content-protection/payloads.tf`](./content-protection/payloads.tf) — nothing
else in the module, the template or the tooling depends on the payload shape.

Generated payloads are validated against `schemas/content-protection-rule.yaml`,
including `additionalProperties: false`, so each condition type emits exactly
the properties it accepts.

Each rule also accepts an optional `raw_json` field that bypasses the
translation entirely, for anything the typed model does not cover.

## Required API access

Content Protector has no separate API endpoint — it rides on the Application
Security API. The API client needs **read-write** access to `/appsec`.
