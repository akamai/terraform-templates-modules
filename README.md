[![Release to Prod](https://github.com/akamai/terraform-templates-modules/actions/workflows/release.yml/badge.svg)](https://github.com/akamai/terraform-templates-modules/actions/workflows/release.yml)

# PS Terraform Templates Modules

The Terraform Modules contained in this repository cover various onboarding scenarios:
* AAP
* AAP+ASM
* AAP
* DSA
* Ion
* Ion-Premier
* AMD - Adaptive Media Delivery
* CPS - DV SAN and Third Party certificates
* Edge DNS (EDNS)
* BMP - API Definitions & Transactional Endpoints
* CPR - Content Protector scraper protection rules
* DOM 

Even though these modules could be used as stand-alone with little tweaking the purpose is to use them via the official [PS Terraform Templates](https://github.com/akamai/terraform-templates).

## Property Manager rule format

| Module | Akamai provider | Rule format |
|--------|-----------------|-------------|
| `delivery` (Ion / Ion-Premier) | `~> 12.0` | `v2026-09-30` |
| `delivery-media` (AMD) | `~> 11.1` | `v2026-07-21` |
