########################################
# Terraform Configuration
########################################

terraform {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 3.0"
    }
  }
  required_version = ">= 1.0"
}

provider "azurerm" {
  features {}
}

########################################
# Resource Group
########################################

resource "azurerm_resource_group" "this" {
  name     = var.resource_group_name
  location = var.location

  tags = {
    environment = var.environment_tag
    project     = "mysql-demo"
  }
}

########################################
# Azure MySQL Flexible Server
########################################

resource "azurerm_mysql_flexible_server" "this" {
  name                   = "mysql-flex-${var.resource_group_name}"
  resource_group_name    = azurerm_resource_group.this.name
  location               = azurerm_resource_group.this.location
  administrator_login    = var.mysql_admin_username
  administrator_password = var.mysql_admin_password

  sku_name = "B_Standard_B1ms"
  version  = "8.0.21"
  zone     = null # No zone redundancy for demo

  storage {
    size_gb = 20
  }

  tags = {
    environment = var.environment_tag
    project     = "mysql-demo"
  }
}

########################################
# MySQL Flexible Database
########################################

resource "azurerm_mysql_flexible_database" "ecommerce" {
  name                = "ecommerce_demo"
  resource_group_name = azurerm_resource_group.this.name
  server_name         = azurerm_mysql_flexible_server.this.name
  charset             = "utf8mb4"
  collation           = "utf8mb4_unicode_ci"
}

########################################
# Firewall Rule — Allow Client IP
########################################

resource "azurerm_mysql_flexible_server_firewall_rule" "client_ip" {
  name                = "allow-client-ip"
  resource_group_name = azurerm_resource_group.this.name
  server_name         = azurerm_mysql_flexible_server.this.name
  start_ip_address    = var.client_ip_address
  end_ip_address      = var.client_ip_address
}

########################################
# Server Configurations
########################################

# Enforce SSL connections
resource "azurerm_mysql_flexible_server_configuration" "require_secure_transport" {
  name                = "require_secure_transport"
  resource_group_name = azurerm_resource_group.this.name
  server_name         = azurerm_mysql_flexible_server.this.name
  value               = "ON"
}

# Enable public network access
resource "azurerm_mysql_flexible_server_configuration" "public_network_access" {
  name                = "public_network_access_enabled"
  resource_group_name = azurerm_resource_group.this.name
  server_name         = azurerm_mysql_flexible_server.this.name
  value               = "ON"
}

# Binary log format — required for Fabric mirroring
resource "azurerm_mysql_flexible_server_configuration" "binlog_format" {
  name                = "binlog_format"
  resource_group_name = azurerm_resource_group.this.name
  server_name         = azurerm_mysql_flexible_server.this.name
  value               = "ROW"
}

# Full row image in binary log — required for Fabric mirroring
resource "azurerm_mysql_flexible_server_configuration" "binlog_row_image" {
  name                = "binlog_row_image"
  resource_group_name = azurerm_resource_group.this.name
  server_name         = azurerm_mysql_flexible_server.this.name
  value               = "FULL"
}

# Binary log expiration — 24 hours (86400 seconds)
resource "azurerm_mysql_flexible_server_configuration" "binlog_expire_logs_seconds" {
  name                = "binlog_expire_logs_seconds"
  resource_group_name = azurerm_resource_group.this.name
  server_name         = azurerm_mysql_flexible_server.this.name
  value               = "86400"
}
