########################################
# Terraform Variables
########################################

variable "resource_group_name" {
  description = "Name of the Azure resource group"
  type        = string
  default     = "rg-mysql-demo"
}

variable "location" {
  description = "Azure region for all resources"
  type        = string
  default     = "eastus"
}

variable "mysql_admin_username" {
  description = "Administrator username for the MySQL Flexible Server"
  type        = string
}

variable "mysql_admin_password" {
  description = "Administrator password for the MySQL Flexible Server"
  type        = string
  sensitive   = true
}

variable "client_ip_address" {
  description = "Client IP address to allow through the firewall"
  type        = string
}

variable "environment_tag" {
  description = "Environment tag applied to all resources"
  type        = string
  default     = "demo"
}
