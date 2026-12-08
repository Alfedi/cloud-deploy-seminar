# Deploys MTG Favorites to Azure, written for an "Azure for Students" subscription.
#
#   Internet -> Container App (Phoenix release) -> PostgreSQL
#                      ^                            either an Azure PostgreSQL Flexible Server
#                      |                            on a private network (default), or any
#          Container Registry                       PostgreSQL you give a URL for
#          (image built on your machine
#           with podman or Docker and pushed)
#
# What differs from a regular subscription:
#   - The region has no default: a Students subscription only allows a few
#     regions, and refuses the rest with a 403 (RequestDisallowedByAzure).
#   - The image is built with local podman (or Docker), because Azure Container Registry
#     Tasks (az acr build) are not available for subscriptions on credits.
#   - The app pulls the image with the registry's admin login, so no role
#     assignment is needed.
#   - Azure PostgreSQL is often denied on Students subscriptions, so the database
#     can be left out and a PostgreSQL URL supplied instead (create_database).
#
# Usage: see the "Deploy to Azure" section of the README.

terraform {
  required_version = ">= 1.5"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 5.0"
    }
    random = {
      source  = "hashicorp/random"
      version = ">= 3.6"
    }
  }

  # The state file contains the generated passwords. For anything beyond a
  # first try, keep it in a private, access-controlled Azure Storage account:
  #
  # backend "azurerm" {
  #   resource_group_name  = "rg-tfstate"
  #   storage_account_name = "<storage account>"
  #   container_name       = "tfstate"
  #   key                  = "mtg-favorites.tfstate"
  # }
}

provider "azurerm" {
  features {}

  subscription_id = var.subscription_id
  tenant_id       = var.tenant_id

  # AzureRM 5 no longer registers resource providers on its own. If registering
  # is refused with a 403, set register_resource_providers to false and run the
  # az provider register commands from the README instead.
  resource_providers_to_register = var.register_resource_providers ? [
    "Microsoft.App",
    "Microsoft.ContainerRegistry",
    "Microsoft.DBforPostgreSQL",
    "Microsoft.Network",
    "Microsoft.OperationalInsights",
  ] : []
}

# ---------------------------------------------------------------------------
# Input variables
# ---------------------------------------------------------------------------

variable "subscription_id" {
  description = "Azure subscription to deploy into. Find it with: az account show --query id -o tsv"
  type        = string
}

variable "tenant_id" {
  description = "Azure AD tenant (directory) of the subscription. Set it if you belong to several directories, for example your school's and a personal one. Find it with: az account show --query tenantId -o tsv"
  type        = string
  default     = null
}

variable "location" {
  description = <<-EOT
    Azure region, written as its short name, such as "eastus" or "swedencentral".
    Azure for Students only allows a few regions and the list differs per account.
    Find yours in the portal under Azure Policy > Assignments > "Allowed resource
    deployment regions" > Allowed locations. Any other region is refused with a 403.
  EOT
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9]+$", var.location))
    error_message = "Use the region's short name in lowercase without spaces, for example eastus."
  }
}

variable "allowed_ip_cidrs" {
  description = <<-EOT
    IP ranges allowed to open the app, in CIDR notation, such as ["203.0.113.5/32"].
    The app has no login, so anyone who can reach it can change the shared
    favorites list. Use ["0.0.0.0/0"] only if you really want it open to everyone.
  EOT
  type        = list(string)

  validation {
    condition     = length(var.allowed_ip_cidrs) > 0 && alltrue([for c in var.allowed_ip_cidrs : can(cidrhost(c, 0))])
    error_message = "Give at least one valid CIDR range, for example 203.0.113.5/32."
  }
}

variable "name_prefix" {
  description = "Short prefix for resource names: 3 to 10 lowercase letters and digits, starting with a letter."
  type        = string
  default     = "mtgfav"

  validation {
    condition     = can(regex("^[a-z][a-z0-9]{2,9}$", var.name_prefix))
    error_message = "Use 3 to 10 lowercase letters and digits, starting with a letter."
  }
}

variable "register_resource_providers" {
  description = "Let Terraform register the Azure resource providers it needs. Set to false if that is refused with a 403 and register them with the Azure CLI instead."
  type        = bool
  default     = true
}

variable "create_database" {
  description = "Create an Azure Database for PostgreSQL Flexible Server. Set to false if your subscription denies it, and set database_url instead."
  type        = bool
  default     = true
}

variable "database_url" {
  description = "PostgreSQL URL of a database you host elsewhere, such as ecto://USER:PASSWORD@HOST/DATABASE. Only used when create_database is false. The database must already exist. Prefer TF_VAR_database_url over writing it in a file."
  type        = string
  default     = null
  sensitive   = true
}

variable "postgres_sku_name" {
  description = "PostgreSQL Flexible Server size. Burstable sizes are not offered in every region."
  type        = string
  default     = "B_Standard_B1ms"
}

variable "postgres_storage_mb" {
  description = "Database storage in MB. It can be increased later but never decreased."
  type        = number
  default     = 32768
}

variable "postgres_password" {
  description = "Database admin password. Leave unset to generate one. Prefer TF_VAR_postgres_password over writing it in a file."
  type        = string
  default     = null
  sensitive   = true
}

variable "secret_key_base" {
  description = "Phoenix SECRET_KEY_BASE, at least 64 characters. Leave unset to generate one."
  type        = string
  default     = null
  sensitive   = true
}

variable "build_image" {
  description = "Build the container image on this machine and push it to the registry during apply. Needs podman (or Docker) and the Azure CLI signed in. Set to false to push your own image and set image_tag."
  type        = bool
  default     = true
}

variable "container_engine" {
  description = "Command used to build and push the image: podman or docker."
  type        = string
  default     = "podman"

  validation {
    condition     = contains(["podman", "docker"], var.container_engine)
    error_message = "Use podman or docker."
  }
}

variable "image_tag" {
  description = "Image tag to deploy. Leave unset to use a tag derived from the source files. Required when build_image is false."
  type        = string
  default     = null
}

variable "tags" {
  description = "Tags added to every resource."
  type        = map(string)
  default     = {}
}

# ---------------------------------------------------------------------------
# Names, secrets and the image tag
# ---------------------------------------------------------------------------

resource "random_string" "suffix" {
  length  = 6
  lower   = true
  upper   = false
  numeric = true
  special = false
}

resource "random_password" "postgres" {
  length      = 32
  special     = false
  min_lower   = 1
  min_upper   = 1
  min_numeric = 1
}

resource "random_password" "secret_key_base" {
  length  = 64
  special = false
}

locals {
  suffix   = random_string.suffix.result
  app_name = "${var.name_prefix}-app"
  tags     = merge({ app = "mtg-favorites" }, var.tags)

  db_name  = "mtg_favorites_prod"
  db_admin = "mtgadmin"

  postgres_password = coalesce(var.postgres_password, random_password.postgres.result)
  secret_key_base   = coalesce(var.secret_key_base, random_password.secret_key_base.result)

  # "0.0.0.0/0" means no restriction.
  open_to_world = contains(var.allowed_ip_cidrs, "0.0.0.0/0")

  # The image tag follows the source files, so changing the code builds and
  # deploys a new image. Generated assets are left out because the Docker build
  # ignores them.
  project_root = abspath("${path.module}/..")
  source_files = [
    for f in sort(tolist(setunion(
      fileset(local.project_root, "{lib,priv,assets,config,rel}/**"),
      fileset(local.project_root, "{mix.exs,mix.lock,Dockerfile}"),
    ))) : f if !startswith(f, "priv/static/assets/") && f != "priv/static/cache_manifest.json"
  ]
  source_hash = sha1(join("\n", [for f in local.source_files : "${f}:${filesha1("${local.project_root}/${f}")}"]))
  image_repo  = "mtg_favorites"
  image_tag   = coalesce(var.image_tag, substr(local.source_hash, 0, 12))
  image       = "${azurerm_container_registry.main.login_server}/${local.image_repo}:${local.image_tag}"

  # Environment variables of the app. The secret ones name a Container Apps
  # secret instead of holding the value. The app reads either DATABASE_URL or
  # the separate POSTGRES_* variables (see config/runtime.exs).
  plain_env = merge(
    {
      PHX_HOST     = "${local.app_name}.${azurerm_container_app_environment.main.default_domain}"
      PHX_SCHEME   = "https"
      PHX_URL_PORT = "443"
      PORT         = "4000"
      POSTGRES_SSL = "true"
    },
    var.create_database ? {
      POSTGRES_HOST = one(azurerm_postgresql_flexible_server.main[*].fqdn)
      POSTGRES_PORT = "5432"
      POSTGRES_USER = local.db_admin
      POSTGRES_DB   = local.db_name
    } : {}
  )

  secret_env = merge(
    { SECRET_KEY_BASE = "secret-key-base" },
    var.create_database ? { POSTGRES_PASSWORD = "postgres-password" } : {},
    var.create_database ? {} : { DATABASE_URL = "database-url" },
  )
}

# ---------------------------------------------------------------------------
# Resource group and network
# ---------------------------------------------------------------------------

resource "azurerm_resource_group" "main" {
  name     = "rg-${var.name_prefix}"
  location = var.location
  tags     = local.tags
}

resource "azurerm_virtual_network" "main" {
  name                = "vnet-${var.name_prefix}"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  address_space       = ["10.20.0.0/16"]
  tags                = local.tags
}

# Subnet for the Container Apps environment.
resource "azurerm_subnet" "apps" {
  name                 = "snet-apps"
  resource_group_name  = azurerm_resource_group.main.name
  virtual_network_name = azurerm_virtual_network.main.name
  address_prefixes     = ["10.20.0.0/24"]

  delegation {
    name = "container-apps"

    service_delegation {
      name    = "Microsoft.App/environments"
      actions = ["Microsoft.Network/virtualNetworks/subnets/join/action"]
    }
  }
}

# ---------------------------------------------------------------------------
# Database (skipped when create_database is false)
# ---------------------------------------------------------------------------

# Subnet for the database. Nothing else can be placed in it.
resource "azurerm_subnet" "postgres" {
  count = var.create_database ? 1 : 0

  name                 = "snet-postgres"
  resource_group_name  = azurerm_resource_group.main.name
  virtual_network_name = azurerm_virtual_network.main.name
  address_prefixes     = ["10.20.1.0/24"]

  delegation {
    name = "postgres"

    service_delegation {
      name    = "Microsoft.DBforPostgreSQL/flexibleServers"
      actions = ["Microsoft.Network/virtualNetworks/subnets/join/action"]
    }
  }
}

resource "azurerm_private_dns_zone" "postgres" {
  count = var.create_database ? 1 : 0

  name                = "${var.name_prefix}.private.postgres.database.azure.com"
  resource_group_name = azurerm_resource_group.main.name
  tags                = local.tags
}

resource "azurerm_private_dns_zone_virtual_network_link" "postgres" {
  count = var.create_database ? 1 : 0

  name                = "postgres-vnet-link"
  private_dns_zone_id = azurerm_private_dns_zone.postgres[0].id
  virtual_network_id  = azurerm_virtual_network.main.id
  tags                = local.tags
}

resource "azurerm_postgresql_flexible_server" "main" {
  count = var.create_database ? 1 : 0

  name                = "psql-${var.name_prefix}-${local.suffix}"
  resource_group_name = azurerm_resource_group.main.name
  location            = azurerm_resource_group.main.location

  version               = "17"
  sku_name              = var.postgres_sku_name
  storage_mb            = var.postgres_storage_mb
  backup_retention_days = 7

  administrator_login    = local.db_admin
  administrator_password = local.postgres_password

  # Private access only: the server has no public address.
  delegated_subnet_id           = azurerm_subnet.postgres[0].id
  private_dns_zone_id           = azurerm_private_dns_zone.postgres[0].id
  public_network_access_enabled = false

  tags = local.tags

  # Azure picks the availability zone itself when the server is created. The
  # provider then reports it as a change from the empty setting and refuses to
  # plan ("zone can only be changed when exchanged with ... standby_availability_zone").
  lifecycle {
    ignore_changes = [zone]
  }

  depends_on = [azurerm_private_dns_zone_virtual_network_link.postgres]
}

resource "azurerm_postgresql_flexible_server_database" "main" {
  count = var.create_database ? 1 : 0

  name      = local.db_name
  server_id = azurerm_postgresql_flexible_server.main[0].id
  charset   = "UTF8"
  collation = "en_US.utf8"
}

# ---------------------------------------------------------------------------
# Container registry and the image build
# ---------------------------------------------------------------------------

resource "azurerm_container_registry" "main" {
  name                = "acr${var.name_prefix}${local.suffix}"
  resource_group_name = azurerm_resource_group.main.name
  location            = azurerm_resource_group.main.location
  sku                 = "Basic"

  # The app pulls images with the admin login. This avoids a role assignment,
  # which some Students subscriptions refuse with a 403. The admin password is
  # kept as a Container Apps secret and in the Terraform state.
  admin_enabled = true

  tags = local.tags
}

# Builds the Dockerfile in this repository with podman (or Docker) on this
# machine and pushes the result. Azure Container Registry Tasks (az acr build)
# are not available on Students subscriptions, so the build cannot run in Azure.
# Needs the engine to be working (on macOS and Windows, podman needs its
# machine started) and the Azure CLI signed in (az login). Runs again when the
# source changes. The platform is fixed because Container Apps runs amd64 only,
# even if you build on an Apple Silicon Mac. DOCKER_COMMAND tells az acr login
# which tool to log in with; it defaults to docker.
resource "terraform_data" "build_image" {
  count = var.build_image ? 1 : 0

  triggers_replace = [azurerm_container_registry.main.id, local.image_tag]

  provisioner "local-exec" {
    working_dir = local.project_root

    environment = {
      DOCKER_COMMAND = var.container_engine
    }

    command = "az acr login --subscription ${var.subscription_id} --name ${azurerm_container_registry.main.name} && ${var.container_engine} build --platform linux/amd64 -t ${local.image} . && ${var.container_engine} push ${local.image}"
  }
}

# ---------------------------------------------------------------------------
# The app
# ---------------------------------------------------------------------------

resource "azurerm_log_analytics_workspace" "main" {
  name                = "log-${var.name_prefix}"
  resource_group_name = azurerm_resource_group.main.name
  location            = azurerm_resource_group.main.location
  sku                 = "PerGB2018"
  retention_in_days   = 30
  tags                = local.tags
}

# A Students subscription may only have one Container Apps environment.
resource "azurerm_container_app_environment" "main" {
  name                       = "cae-${var.name_prefix}"
  resource_group_name        = azurerm_resource_group.main.name
  location                   = azurerm_resource_group.main.location
  logs_destination           = "log-analytics"
  log_analytics_workspace_id = azurerm_log_analytics_workspace.main.id
  infrastructure_subnet_id   = azurerm_subnet.apps.id
  tags                       = local.tags

  # Pay-per-use capacity. Do not add minimum_count or maximum_count here: they
  # are ignored for this profile type and cause a permanent diff.
  workload_profile {
    name                  = "Consumption"
    workload_profile_type = "Consumption"
  }
}

resource "azurerm_container_app" "app" {
  name                         = local.app_name
  resource_group_name          = azurerm_resource_group.main.name
  container_app_environment_id = azurerm_container_app_environment.main.id
  workload_profile_name        = "Consumption"
  revision_mode                = "Single"
  tags                         = local.tags

  registry {
    server               = azurerm_container_registry.main.login_server
    username             = azurerm_container_registry.main.admin_username
    password_secret_name = "registry-password"
  }

  # Kept as Container Apps secrets, not as plain environment variables.
  secret {
    name  = "registry-password"
    value = azurerm_container_registry.main.admin_password
  }

  secret {
    name  = "secret-key-base"
    value = local.secret_key_base
  }

  dynamic "secret" {
    for_each = var.create_database ? [1] : []

    content {
      name  = "postgres-password"
      value = local.postgres_password
    }
  }

  dynamic "secret" {
    for_each = var.create_database ? [] : [1]

    content {
      name  = "database-url"
      value = var.database_url
    }
  }

  ingress {
    external_enabled           = true
    target_port                = 4000
    transport                  = "auto"
    allow_insecure_connections = false

    traffic_weight {
      latest_revision = true
      percentage      = 100
    }

    dynamic "ip_security_restriction" {
      for_each = local.open_to_world ? {} : { for i, cidr in var.allowed_ip_cidrs : "allow-${i}" => cidr }

      content {
        name             = ip_security_restriction.key
        action           = "Allow"
        ip_address_range = ip_security_restriction.value
      }
    }
  }

  template {
    # One replica only: the Scryfall rate limiter and cache live in the memory
    # of each instance, so more replicas would exceed Scryfall's request limit.
    min_replicas = 1
    max_replicas = 1

    container {
      name   = "app"
      image  = local.image
      cpu    = 0.5
      memory = "1Gi"

      # Run pending migrations, then start the server (as in docker-compose.yml).
      command = ["/bin/sh", "-c", "/app/bin/migrate && exec /app/bin/server"]

      dynamic "env" {
        for_each = local.plain_env

        content {
          name  = env.key
          value = env.value
        }
      }

      dynamic "env" {
        for_each = local.secret_env

        content {
          name        = env.key
          secret_name = env.value
        }
      }
    }
  }

  lifecycle {
    precondition {
      condition     = var.build_image || var.image_tag != null
      error_message = "When build_image is false, set image_tag to a tag that already exists in the registry."
    }

    precondition {
      condition     = var.create_database || var.database_url != null
      error_message = "When create_database is false, set database_url to the PostgreSQL URL the app should use."
    }
  }

  depends_on = [
    terraform_data.build_image,
    azurerm_postgresql_flexible_server_database.main,
  ]
}

# ---------------------------------------------------------------------------
# Outputs
# ---------------------------------------------------------------------------

output "app_url" {
  description = "Address of the app."
  value       = "https://${azurerm_container_app.app.ingress[0].fqdn}"
}

output "resource_group" {
  description = "Resource group that holds everything."
  value       = azurerm_resource_group.main.name
}

output "container_registry" {
  description = "Registry the image is pushed to."
  value       = azurerm_container_registry.main.name
}

output "image" {
  description = "Image that is deployed."
  value       = local.image
}

output "postgres_host" {
  description = "Azure database host name, or null when create_database is false. It resolves only inside the private network."
  value       = one(azurerm_postgresql_flexible_server.main[*].fqdn)
}