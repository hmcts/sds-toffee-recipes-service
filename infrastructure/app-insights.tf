data "azurerm_application_insights" "ai" {
  count               = var.env == "sbox" ? 0 : 1
  name                = "${var.product}-${var.env}"
  resource_group_name = "${var.product}-shared-infrastructure-${var.env}"
}

locals {
  app_insights_config = var.env == "sbox" ? null : jsonencode(
    merge(
      jsondecode(
      file("${path.module}/../lib/applicationinsights.json")), { connectionString = data.azurerm_application_insights.ai[0].connection_string }
    )
  )
}

resource "azurerm_key_vault_secret" "app_insights_config" {
  count        = var.env == "sbox" ? 0 : 1
  name         = "${var.component}-app-insights-config"
  value        = local.app_insights_config
  key_vault_id = data.azurerm_key_vault.key_vault[0].id
}

moved {
  from = azurerm_key_vault_secret.app_insights_config
  to   = azurerm_key_vault_secret.app_insights_config[0]
}
