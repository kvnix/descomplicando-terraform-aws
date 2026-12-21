locals {
  environment = "dev"
  name_prefix = lower(replace("${local.environment}-${var.client}-${var.project}", " ", "-"))
  vpc_prefix  = lower(replace("${local.environment}-${var.client}", " ", "-"))

  common_tags = {
    Project     = var.project
    Environment = local.environment
    Client      = var.client
    ManagedBy   = var.devops_manager
  }
}