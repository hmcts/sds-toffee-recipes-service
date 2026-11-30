provider "azurerm" {
  features {}
}

provider "azurerm" {
  features {}
  resource_provider_registrations = "none"
  alias                           = "postgres_network"
  subscription_id                 = var.aks_subscription_id
}

locals {
  app = "recipe-backend"

  create_api = var.env != "preview" && var.env != "spreview"

  # list of the thumbprints of the SSL certificates that should be accepted by the API (gateway)
  allowed_certificate_thumbprints = [
    # API tests
    var.api_gateway_test_certificate_thumbprint,
    "29390B7A235C692DACD93FA0AB90081867177BEC"
  ]

  thumbprints_in_quotes     = formatlist("&quot;%s&quot;", local.allowed_certificate_thumbprints)
  thumbprints_in_quotes_str = join(",", local.thumbprints_in_quotes)
  api_policy                = replace(file("template/api-policy.xml"), "ALLOWED_CERTIFICATE_THUMBPRINTS", local.thumbprints_in_quotes_str)
  api_base_path             = "${var.product}-recipes-api"
  shared_infra_rg           = "${var.product}-shared-infrastructure-${var.env}"
  vault_name                = "${var.product}si-${var.env}"
}

data "azurerm_subnet" "postgres" {
  name                 = "iaas"
  resource_group_name  = "ss-${var.env}-network-rg"
  virtual_network_name = "ss-${var.env}-vnet"
}

data "azurerm_key_vault" "key_vault" {
  count               = var.env == "sbox" ? 0 : 1
  name                = local.vault_name
  resource_group_name = local.shared_infra_rg
}

resource "azurerm_key_vault_secret" "POSTGRES-USER" {
  count        = var.env == "sbox" ? 0 : 1
  name         = "recipe-backend-POSTGRES-USER"
  value        = module.postgresql_flexible.username
  key_vault_id = data.azurerm_key_vault.key_vault[0].id
}

resource "azurerm_key_vault_secret" "POSTGRES-PASS" {
  count        = var.env == "sbox" ? 0 : 1
  name         = "recipe-backend-POSTGRES-PASS"
  value        = module.postgresql_flexible.password
  key_vault_id = data.azurerm_key_vault.key_vault[0].id
}

resource "azurerm_key_vault_secret" "POSTGRES_HOST" {
  count        = var.env == "sbox" ? 0 : 1
  name         = "recipe-backend-POSTGRES-HOST"
  value        = module.postgresql_flexible.fqdn
  key_vault_id = data.azurerm_key_vault.key_vault[0].id
}


resource "azurerm_key_vault_secret" "POSTGRES_DATABASE" {
  count        = var.env == "sbox" ? 0 : 1
  name         = "recipe-backend-POSTGRES-DATABASE"
  value        = "toffee"
  key_vault_id = data.azurerm_key_vault.key_vault[0].id
}

resource "azurerm_key_vault_secret" "POSTGRES_DATABASE-SOURCE2" {
  count        = var.env == "sbox" ? 0 : 1
  name         = "recipe-backend-POSTGRES-DATABASE-SOURCE2"
  value        = "toffee"
  key_vault_id = data.azurerm_key_vault.key_vault[0].id
}
resource "azurerm_key_vault_secret" "POSTGRES_DATABASE-DESTINATION" {
  count        = var.env == "sbox" ? 0 : 1
  name         = "recipe-backend-POSTGRES-DATABASE-DESTINATION"
  value        = "toffee"
  key_vault_id = data.azurerm_key_vault.key_vault[0].id
}

moved {
  from = azurerm_key_vault_secret.POSTGRES-USER
  to   = azurerm_key_vault_secret.POSTGRES-USER[0]
}

moved {
  from = azurerm_key_vault_secret.POSTGRES-PASS
  to   = azurerm_key_vault_secret.POSTGRES-PASS[0]
}

moved {
  from = azurerm_key_vault_secret.POSTGRES_HOST
  to   = azurerm_key_vault_secret.POSTGRES_HOST[0]
}

moved {
  from = azurerm_key_vault_secret.POSTGRES_DATABASE
  to   = azurerm_key_vault_secret.POSTGRES_DATABASE[0]
}

moved {
  from = azurerm_key_vault_secret.POSTGRES_DATABASE-SOURCE2
  to   = azurerm_key_vault_secret.POSTGRES_DATABASE-SOURCE2[0]
}

moved {
  from = azurerm_key_vault_secret.POSTGRES_DATABASE-DESTINATION
  to   = azurerm_key_vault_secret.POSTGRES_DATABASE-DESTINATION[0]
}

module "postgresql_flexible" {
  providers = {
    azurerm.postgres_network = azurerm.postgres_network
  }

  source        = "git@github.com:hmcts/terraform-module-postgresql-flexible?ref=master"
  env           = var.env
  product       = var.product
  name          = "${var.product}-v14-flexible"
  component     = var.component
  business_area = "sds"
  location      = var.location
  create_mode   = var.env == "sbox" ? "Default" : "Update"

  common_tags          = var.common_tags
  admin_user_object_id = var.jenkins_AAD_objectId
  pgsql_databases = [
    {
      name : "toffee"
    }
  ]

  pgsql_version = "18"
  pgsql_sku     = var.pgsql_sku
}

# DTSPO-32691: temporarily disabled to destroy the unused sandbox App Service Plan.
# Re-enable (uncomment) to recreate it.
# module "app_service_plan" {
#   source = "git@github.com:hmcts/cnp-module-app-service-plan?ref=master"
#
#   asp_name            = var.product
#   env                 = var.env
#   location            = var.location
#   resource_group_name = local.shared_infra_rg
#   asp_sku_size        = var.asp_sku_size
#   asp_capacity        = var.asp_capacity
#   common_tags         = var.common_tags
# }
