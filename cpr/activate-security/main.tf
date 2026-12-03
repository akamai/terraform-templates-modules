/**
 * # Activation: Application Security Configuration (Content Protector)
 *
 * Activates a new version of an existing Application Security configuration on
 * the Akamai staging and/or production networks, following Akamai Professional
 * Services best practices.
 *
 * Content Protector rules live inside the AppSec configuration, so activating
 * them is the same operation as activating the configuration itself. This
 * module mirrors `aap-asm/activate-security`; it is kept separate so the CPR
 * template does not take a dependency on the AAP+ASM module release cadence.
 *
 * The `activate_to_*` / `activation_to_*_exists` flag pairs are driven by
 * `deploy.ps1`, which inspects Terraform state for existing activation
 * resources. This is what lets a later `-Save` run leave an existing
 * activation in place instead of tearing it down.
 *
 */

data "akamai_appsec_configuration" "config" {
  name = var.config_name
}

resource "akamai_appsec_activations" "staging" {
  count               = var.activate_to_staging || var.activation_to_staging_exists ? 1 : 0
  network             = "STAGING"
  config_id           = var.config_id
  version             = var.activate_to_staging ? data.akamai_appsec_configuration.config.latest_version : data.akamai_appsec_configuration.config.staging_version
  note                = var.activation_notes
  notification_emails = var.notification_emails

  timeouts {
    default = "15m"
  }

  lifecycle {
    ignore_changes = [note]
  }
}

resource "akamai_appsec_activations" "production" {
  count               = var.activate_to_production || var.activation_to_production_exists ? 1 : 0
  network             = "PRODUCTION"
  config_id           = var.config_id
  version             = var.activate_to_production ? data.akamai_appsec_configuration.config.latest_version : data.akamai_appsec_configuration.config.production_version
  note                = var.activation_notes
  notification_emails = var.notification_emails

  timeouts {
    default = "30m"
  }

  lifecycle {
    ignore_changes = [note]
  }
}
