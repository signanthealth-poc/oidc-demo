# Configure the Azure Provider
terraform {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~>3.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~>3.1"
    }
  }
  required_version = ">= 1.0"
}

# Configure the Microsoft Azure Provider
provider "azurerm" {
  features {}
}

# Generate a random suffix for unique resource names
resource "random_id" "suffix" {
  byte_length = 4
}

# Variables
variable "app_name" {
  description = "Name of the application"
  type        = string
  default     = "oidc-demo-app"
}

variable "location" {
  description = "Azure region for resources"
  type        = string
  default     = "East US"
}

variable "environment" {
  description = "Environment name"
  type        = string
  default     = "demo"
}

# Local values
locals {
  resource_suffix = random_id.suffix.hex
  common_tags = {
    Environment   = var.environment
    Project      = "OIDC-Demo"
    ManagedBy    = "Terraform"
    CreatedDate  = formatdate("YYYY-MM-DD", timestamp())
  }
}

# Create Resource Group
resource "azurerm_resource_group" "main" {
  name     = "rg-${var.app_name}-${var.environment}-${local.resource_suffix}"
  location = var.location
  tags     = local.common_tags
}

# Create App Service Plan
resource "azurerm_service_plan" "main" {
  name                = "asp-${var.app_name}-${var.environment}-${local.resource_suffix}"
  resource_group_name = azurerm_resource_group.main.name
  location           = azurerm_resource_group.main.location
  os_type            = "Linux"
  sku_name           = "B1"  # Basic tier - suitable for demo
  tags               = local.common_tags
}

# Create Azure Web App
resource "azurerm_linux_web_app" "main" {
  name                = "${var.app_name}-${local.resource_suffix}"
  resource_group_name = azurerm_resource_group.main.name
  location           = azurerm_service_plan.main.location
  service_plan_id    = azurerm_service_plan.main.id
  tags               = local.common_tags

  site_config {
    always_on = false  # Save costs in demo environment
    
    application_stack {
      node_version = "18-lts"
    }

    # Health check endpoint
    health_check_path = "/health"
  }

  app_settings = {
    "ENVIRONMENT"                = var.environment
    "NODE_ENV"                  = "production"
    "WEBSITE_NODE_DEFAULT_VERSION" = "18.17.0"
    
    # Enable Application Insights (optional)
    "APPINSIGHTS_INSTRUMENTATIONKEY" = azurerm_application_insights.main.instrumentation_key
    "APPLICATIONINSIGHTS_CONNECTION_STRING" = azurerm_application_insights.main.connection_string
  }

  # Configure logging
  logs {
    detailed_error_messages = true
    failed_request_tracing  = true
    
    http_logs {
      file_system {
        retention_in_days = 7
        retention_in_mb   = 35
      }
    }
  }
}

# Create Application Insights for monitoring
resource "azurerm_application_insights" "main" {
  name                = "appi-${var.app_name}-${var.environment}-${local.resource_suffix}"
  resource_group_name = azurerm_resource_group.main.name
  location           = azurerm_resource_group.main.location
  application_type   = "Node.JS"
  tags               = local.common_tags
}

# Outputs
output "resource_group_name" {
  description = "Name of the created resource group"
  value       = azurerm_resource_group.main.name
}

output "app_service_name" {
  description = "Name of the created App Service"
  value       = azurerm_linux_web_app.main.name
}

output "app_service_url" {
  description = "URL of the deployed application"
  value       = "https://${azurerm_linux_web_app.main.default_hostname}"
}

output "application_insights_instrumentation_key" {
  description = "Application Insights instrumentation key"
  value       = azurerm_application_insights.main.instrumentation_key
  sensitive   = true
}

output "deployment_summary" {
  description = "Summary of deployed resources"
  value = {
    resource_group = azurerm_resource_group.main.name
    app_service    = azurerm_linux_web_app.main.name
    url           = "https://${azurerm_linux_web_app.main.default_hostname}"
    location      = azurerm_resource_group.main.location
  }
}