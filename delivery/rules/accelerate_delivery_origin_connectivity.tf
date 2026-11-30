
data "akamai_property_rules_builder" "rule_origin_connectivity" {
  rules_v2026_09_30 {
    name                  = "Origin connectivity"
    comments              = "Optimize the connection between edge and origin."
    criteria_must_satisfy = "all"
    behavior {
      dns_async_refresh {
        enabled = true
        timeout = "1h"
      }
    }
  }
}
