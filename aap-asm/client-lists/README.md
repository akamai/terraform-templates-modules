<!-- BEGIN_TF_DOCS -->

# Onboarding: Application Security Configuration for Client Lists

Create the IP block, IP block exceptions, GEO block, ASN block, security bypass, rate control bypass, and
pragma bypass lists for an Application Security Configuration.

Use client\_list\_entries to populate each list. Entries can be plain string values or objects with a value
and optional description and tags. For example:

```hcl
client_list_entries = {
  ipblock = [{
    value       = "203.0.113.10"
    description = "Trusted office address"
    tags        = ["office"]
  }]
  geoblock = ["US", "CA"]
}
```

Set activation\_networks to STAGING and/or PRODUCTION to activate all seven lists on those networks. The
default is no activation; removing a network from the set deactivates the lists there.

Read on to find out which resources are provisioned as part of this
process, and how to customize!

# Usage
Basic usage of this module is as follows:

```hcl
module "example" {
  	 source  = "<module-location>"
  
	 # Required variables
  	 client_lists_prefix  = <string>
  	 config_name  = <string>
  	 contract_id  = <string>
  	 group_id  = <string>
  
	 # Optional variables
  	 activation_networks  = <set(string)> | default: []
  	 client_list_entries  = <object({
    ipblock            = optional(list(any), [])
    ipblock_exceptions = optional(list(any), [])
    geoblock           = optional(list(any), [])
    asnblock           = optional(list(any), [])
    securitybypass     = optional(list(any), [])
    rcbypass           = optional(list(any), [])
    pragmabypass       = optional(list(any), [])
  })> | default: {}
  	 notification_emails  = <list(string)> | default: []
  	 version_notes  = <string> | default: "Managed by Terraform"
}
 ```

## Requirements

| Name | Version |
|------|---------|
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.9.0 |
| <a name="requirement_akamai"></a> [akamai](#requirement\_akamai) | ~> 10.1 |

## Resources

| Name | Type |
|------|------|
| [akamai_clientlist_activation.this](https://registry.terraform.io/providers/akamai/akamai/latest/docs/resources/clientlist_activation) | resource |
| [akamai_clientlist_list.client-lists-asnblock-list](https://registry.terraform.io/providers/akamai/akamai/latest/docs/resources/clientlist_list) | resource |
| [akamai_clientlist_list.client-lists-geoblock-list](https://registry.terraform.io/providers/akamai/akamai/latest/docs/resources/clientlist_list) | resource |
| [akamai_clientlist_list.client-lists-ipblock](https://registry.terraform.io/providers/akamai/akamai/latest/docs/resources/clientlist_list) | resource |
| [akamai_clientlist_list.client-lists-ipblock-list-exceptions](https://registry.terraform.io/providers/akamai/akamai/latest/docs/resources/clientlist_list) | resource |
| [akamai_clientlist_list.client-lists-pragmabypass-list](https://registry.terraform.io/providers/akamai/akamai/latest/docs/resources/clientlist_list) | resource |
| [akamai_clientlist_list.client-lists-rcbypass-list](https://registry.terraform.io/providers/akamai/akamai/latest/docs/resources/clientlist_list) | resource |
| [akamai_clientlist_list.client-lists-securitybypass-list](https://registry.terraform.io/providers/akamai/akamai/latest/docs/resources/clientlist_list) | resource |

## Modules

No modules.

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| <a name="input_client_lists_prefix"></a> [client\_lists\_prefix](#input\_client\_lists\_prefix) | Prefix for the Client Lists | `string` | n/a | yes |
| <a name="input_config_name"></a> [config\_name](#input\_config\_name) | Security configuration name | `string` | n/a | yes |
| <a name="input_contract_id"></a> [contract\_id](#input\_contract\_id) | Akamai Contract ID | `string` | n/a | yes |
| <a name="input_group_id"></a> [group\_id](#input\_group\_id) | Akamai Group ID | `string` | n/a | yes |
| <a name="input_activation_networks"></a> [activation\_networks](#input\_activation\_networks) | Networks on which to activate all seven client lists. Specify STAGING, PRODUCTION, or both. Defaults to no activation; removing a network from this set deactivates the lists there. | `set(string)` | `[]` | no |
| <a name="input_client_list_entries"></a> [client\_list\_entries](#input\_client\_list\_entries) | Entries to add to each client list. Use ipblock, ipblock\_exceptions, geoblock, asnblock, securitybypass, rcbypass, and pragmabypass to configure the corresponding lists. Each entry can be a string or an object with a value and optional description and tags. Values must match the list type, such as an IP address or CIDR, country code, or ASN. | <pre>object({<br/>    ipblock            = optional(list(any), [])<br/>    ipblock_exceptions = optional(list(any), [])<br/>    geoblock           = optional(list(any), [])<br/>    asnblock           = optional(list(any), [])<br/>    securitybypass     = optional(list(any), [])<br/>    rcbypass           = optional(list(any), [])<br/>    pragmabypass       = optional(list(any), [])<br/>  })</pre> | `{}` | no |
| <a name="input_notification_emails"></a> [notification\_emails](#input\_notification\_emails) | Email addresses notified about client list activation and deactivation. | `list(string)` | `[]` | no |
| <a name="input_version_notes"></a> [version\_notes](#input\_version\_notes) | Comments attached to client list activation and deactivation requests. | `string` | `"Managed by Terraform"` | no |

## Outputs

| Name | Description |
|------|-------------|
| <a name="output_client_lists_asnblock_id"></a> [client\_lists\_asnblock\_id](#output\_client\_lists\_asnblock\_id) | ID for the ASN Block Client List |
| <a name="output_client_lists_geoblock_id"></a> [client\_lists\_geoblock\_id](#output\_client\_lists\_geoblock\_id) | ID for the Geo Block Client List |
| <a name="output_client_lists_ipblock_exception_id"></a> [client\_lists\_ipblock\_exception\_id](#output\_client\_lists\_ipblock\_exception\_id) | ID for the IP Block Exceptions Client List |
| <a name="output_client_lists_ipblock_id"></a> [client\_lists\_ipblock\_id](#output\_client\_lists\_ipblock\_id) | ID for the IP Block Client List |
| <a name="output_client_lists_pragmabypass_id"></a> [client\_lists\_pragmabypass\_id](#output\_client\_lists\_pragmabypass\_id) | ID for the Pragma Bypass Client List |
| <a name="output_client_lists_rcbypass_id"></a> [client\_lists\_rcbypass\_id](#output\_client\_lists\_rcbypass\_id) | ID for the Rate Control Bypass Client List |
| <a name="output_client_lists_securitybypass_id"></a> [client\_lists\_securitybypass\_id](#output\_client\_lists\_securitybypass\_id) | ID for the Security Bypass Client List |
<!-- END_TF_DOCS -->