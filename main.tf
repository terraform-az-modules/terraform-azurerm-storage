##-----------------------------------------------------------------------------
# Standard Tagging Module – Applies standard tags to all resources for traceability
##-----------------------------------------------------------------------------
module "labels" {
  source          = "terraform-az-modules/tags/azurerm"
  version         = "1.0.2"
  name            = var.custom_name == null ? var.name : var.custom_name
  location        = var.location
  environment     = var.environment
  managedby       = var.managedby
  label_order     = var.label_order
  repository      = var.repository
  deployment_mode = var.deployment_mode
  extra_tags      = var.extra_tags
}

##-----------------------------------------------------------------------------------------------------
## Storage Account - Create a Storage account with custormer managed key encryption and its components.
##-----------------------------------------------------------------------------------------------------
resource "azurerm_storage_account" "storage" {
  count                             = var.enabled ? 1 : 0
  name                              = var.storage_account_name
  resource_group_name               = var.resource_group_name
  location                          = var.location
  account_kind                      = var.account_kind
  account_tier                      = var.account_tier
  access_tier                       = var.access_tier
  account_replication_type          = var.account_replication_type
  https_traffic_only_enabled        = var.enable_https_traffic_only
  min_tls_version                   = var.min_tls_version
  is_hns_enabled                    = var.is_hns_enabled
  sftp_enabled                      = var.sftp_enabled
  shared_access_key_enabled         = var.shared_access_key_enabled
  public_network_access_enabled     = var.public_network_access_enabled
  infrastructure_encryption_enabled = var.infrastructure_encryption_enabled
  default_to_oauth_authentication   = var.default_to_oauth_authentication
  cross_tenant_replication_enabled  = var.cross_tenant_replication_enabled
  allow_nested_items_to_be_public   = var.allow_nested_items_to_be_public
  large_file_share_enabled          = var.large_file_share_enabled
  edge_zone                         = var.edge_zone
  nfsv3_enabled                     = var.nfsv3_enabled
  table_encryption_key_type         = var.table_encryption_key_type
  queue_encryption_key_type         = var.queue_encryption_key_type
  allowed_copy_scope                = var.allowed_copy_scope
  local_user_enabled                = var.local_user_enabled
  tags                              = module.labels.tags

  dynamic "blob_properties" {
    for_each = (
      var.account_kind != "FileStorage" && (var.storage_blob_data_protection != null || var.storage_blob_cors_rule != null) ? [1] : []
    )
    content {
      change_feed_enabled      = var.nfsv3_enabled || var.sftp_enabled ? false : var.storage_blob_data_protection.change_feed_enabled
      versioning_enabled       = var.nfsv3_enabled || var.sftp_enabled ? false : var.storage_blob_data_protection.versioning_enabled
      last_access_time_enabled = var.nfsv3_enabled || var.sftp_enabled ? false : var.storage_blob_data_protection.last_access_time_enabled

      dynamic "cors_rule" {
        for_each = var.storage_blob_cors_rule != null ? [1] : []
        content {
          allowed_headers    = var.storage_blob_cors_rule.allowed_headers
          allowed_methods    = var.storage_blob_cors_rule.allowed_methods
          allowed_origins    = var.storage_blob_cors_rule.allowed_origins
          exposed_headers    = var.storage_blob_cors_rule.exposed_headers
          max_age_in_seconds = var.storage_blob_cors_rule.max_age_in_seconds
        }
      }

      dynamic "delete_retention_policy" {
        for_each = var.storage_blob_data_protection.delete_retention_policy_in_days > 0 ? [1] : []
        content {
          days = var.storage_blob_data_protection.delete_retention_policy_in_days
        }
      }

      dynamic "container_delete_retention_policy" {
        for_each = var.storage_blob_data_protection.container_delete_retention_policy_in_days > 0 ? [1] : []
        content {
          days = var.storage_blob_data_protection.container_delete_retention_policy_in_days
        }
      }

      dynamic "restore_policy" {
        for_each = var.restore_policy ? [1] : []
        content {
          days = var.storage_blob_data_protection.container_delete_retention_policy_in_days - 1
        }
      }
    }
  }

  dynamic "sas_policy" {
    for_each = var.enable_sas_policy ? var.sas_policy_settings : []
    content {
      expiration_period = sas_policy.value.expiration_period
      expiration_action = sas_policy.value.expiration_action
    }
  }

  dynamic "custom_domain" {
    for_each = var.custom_domain_name != null ? [1] : []
    content {
      name          = var.custom_domain_name
      use_subdomain = var.use_subdomain
    }
  }

  dynamic "azure_files_authentication" {
    for_each = var.file_share_authentication != null ? [1] : []
    content {
      directory_type                 = var.file_share_authentication.directory_type
      default_share_level_permission = var.file_share_authentication.default_share_level_permission

      dynamic "active_directory" {
        for_each = var.file_share_authentication.directory_type == "AD" ? [var.file_share_authentication.active_directory] : []
        iterator = ad
        content {
          storage_sid         = ad.value.storage_sid
          domain_name         = ad.value.domain_name
          domain_sid          = ad.value.domain_sid
          domain_guid         = ad.value.domain_guid
          forest_name         = ad.value.forest_name
          netbios_domain_name = ad.value.netbios_domain_name
        }
      }
    }
  }

  dynamic "routing" {
    for_each = var.enable_routing ? var.routing : []
    content {
      publish_internet_endpoints  = routing.value.publish_internet_endpoints
      publish_microsoft_endpoints = routing.value.publish_microsoft_endpoints
      choice                      = routing.value.choice
    }
  }

  dynamic "share_properties" {
    for_each = var.file_share_cors_rules != null || var.file_share_retention_policy_in_days != null || var.file_share_properties_smb != null ? [1] : []
    content {
      dynamic "cors_rule" {
        for_each = var.enable_file_share_cors_rules ? var.file_share_cors_rules : []
        content {
          allowed_headers    = file_share_cors_rules.value.allowed_headers
          allowed_methods    = file_share_cors_rules.value.allowed_methods
          allowed_origins    = file_share_cors_rules.value.allowed_origins
          exposed_headers    = file_share_cors_rules.value.exposed_headers
          max_age_in_seconds = file_share_cors_rules.value.max_age_in_seconds
        }
      }

      dynamic "retention_policy" {
        for_each = var.file_share_retention_policy_in_days != null ? [1] : []
        content {
          days = var.file_share_retention_policy_in_days
        }
      }

      dynamic "smb" {
        for_each = var.file_share_properties_smb != null ? [1] : []
        content {
          authentication_types            = var.file_share_properties_smb.authentication_types
          channel_encryption_type         = var.file_share_properties_smb.channel_encryption_type
          kerberos_ticket_encryption_type = var.file_share_properties_smb.kerberos_ticket_encryption_type
          versions                        = var.file_share_properties_smb.versions
          multichannel_enabled            = var.file_share_properties_smb.multichannel_enabled
        }
      }
    }
  }

  dynamic "identity" {
    for_each = var.cmk_encryption_enabled && var.identity_type != null ? [1] : []
    content {
      type         = var.identity_type
      identity_ids = var.identity_type == "UserAssigned" ? azurerm_user_assigned_identity.identity[*].id : null
    }
  }

  dynamic "customer_managed_key" {
    for_each = var.cmk_encryption_enabled ? [1] : []
    content {
      key_vault_key_id          = var.key_vault_id != null ? azurerm_key_vault_key.kvkey[0].id : null
      user_assigned_identity_id = var.key_vault_id != null ? azurerm_user_assigned_identity.identity[0].id : null
    }
  }
}

##-----------------------------------------------------------------------------
## Static Website - Create a static website for storage account.
##-----------------------------------------------------------------------------
resource "azurerm_storage_account_static_website" "static_website" {
  count              = var.enabled && var.enable_static_website ? 1 : 0
  storage_account_id = azurerm_storage_account.storage[0].id
  error_404_document = var.error_404_document
  index_document     = var.index_document
}

##-----------------------------------------------------------------------------
## Queue Properties - Create a queue properties for storage account .
##-----------------------------------------------------------------------------
resource "azurerm_storage_account_queue_properties" "queue_properties" {
  count              = local.create_queue_properties ? 1 : 0
  storage_account_id = azurerm_storage_account.storage[0].id

  dynamic "logging" {
    for_each = var.queue_properties_logging != null && contains(["Storage", "StorageV2"], var.account_kind) ? [1] : []
    content {
      delete                = var.queue_properties_logging.delete
      read                  = var.queue_properties_logging.read
      write                 = var.queue_properties_logging.write
      version               = var.queue_properties_logging.version
      retention_policy_days = var.queue_properties_logging.retention_policy_days
    }
  }

  dynamic "hour_metrics" {
    for_each = var.enable_hour_metrics ? var.hour_metrics : {}
    content {
      include_apis          = hour_metrics.value.include_apis
      version               = hour_metrics.value.version
      retention_policy_days = hour_metrics.value.retention_policy_days
    }
  }

  dynamic "minute_metrics" {
    for_each = var.enable_minute_metrics ? var.minute_metrics : []
    content {
      version               = minute_metrics.value.version
      include_apis          = minute_metrics.value.include_apis
      retention_policy_days = minute_metrics.value.retention_policy_days
    }
  }
}

##-----------------------------------------------------------------------------
## Key Vault - Creates a key vault that will be used for encryption.
##-----------------------------------------------------------------------------
resource "azurerm_key_vault_key" "kvkey" {
  depends_on      = [azurerm_role_assignment.identity_assigned, azurerm_role_assignment.rbac_keyvault_crypto_officer]
  count           = var.enabled && var.cmk_encryption_enabled ? 1 : 0
  name            = var.resource_position_prefix ? format("cmk-key-st-%s", local.name) : format("%s-cmk-key-st", local.name)
  expiration_date = var.expiration_date
  key_vault_id    = var.key_vault_id
  key_type        = var.key_type
  key_size        = var.key_size
  tags            = module.labels.tags
  key_opts        = var.key_opts

  dynamic "rotation_policy" {
    for_each = var.rotation_policy_enabled ? var.rotation_policy : {}
    content {
      automatic {
        time_before_expiry = rotation_policy.value.time_before_expiry
      }

      expire_after         = rotation_policy.value.expire_after
      notify_before_expiry = rotation_policy.value.notify_before_expiry
    }
  }
}

##--------------------------------------------------------------------------------------
## Network Rules - Creates network rules for controlling access and enhancing security.
##--------------------------------------------------------------------------------------
resource "azurerm_storage_account_network_rules" "network-rules" {
  for_each                   = var.enabled && var.enable_network_rules ? { for i, rule in var.network_rules : i => rule } : {}
  storage_account_id         = azurerm_storage_account.storage[0].id
  default_action             = lookup(each.value, "default_action", "Deny")
  ip_rules                   = lookup(each.value, "ip_rules", null)
  virtual_network_subnet_ids = lookup(each.value, "virtual_network_subnet_ids", null)
  bypass                     = lookup(each.value, "bypass", null)

  dynamic "private_link_access" {
    for_each = var.enable_private_link_access ? var.private_link_access : []
    content {
      endpoint_resource_id = private_link_access.value.endpoint_resource_id
      endpoint_tenant_id   = coalesce(private_link_access.value.endpoint_tenant_id, data.azuread_tenant.current_client_config.tenant_id)
    }
  }
}

##---------------------------------------------------------------------------------------------------------------------------
## Threat Protection - Create threat protection to detect and respond to suspicious or potentially malicious activities.
##---------------------------------------------------------------------------------------------------------------------------
resource "azurerm_advanced_threat_protection" "atp" {
  count              = local.create_advanced_threat_protection ? 1 : 0
  target_resource_id = azurerm_storage_account.storage[0].id
  enabled            = var.enable_advanced_threat_protection
}

##------------------------------------------------------------------------------------------------------------------------------------------
## Storage Container - Defines a container within the storage account to store blobs (objects) such as logs, data files, or media.
##------------------------------------------------------------------------------------------------------------------------------------------
resource "azurerm_storage_container" "container" {
  count                 = var.enabled ? length(var.containers_list) : 0
  name                  = var.containers_list[count.index].name
  storage_account_id    = azurerm_storage_account.storage[0].id
  container_access_type = var.containers_list[count.index].access_type
}

##---------------------------------------------------------------------------------------------------------
## Storage Share - Creates an Azure File Share within the storage account to support file-level storage
## for lift-and-shift applications, legacy workloads, or shared storage needs.
##---------------------------------------------------------------------------------------------------------
resource "azurerm_storage_share" "fileshare" {
  count              = var.enabled ? length(var.file_shares) : 0
  name               = var.file_shares[count.index].name
  storage_account_id = azurerm_storage_account.storage[0].id
  quota              = var.file_shares[count.index].quota
}

##------------------------------------------------------------------------------------------------------
## Storage Table -  Creates an Azure Table within the storage account to provide a NoSQL key-value
## store for structured, non-relational data.
##------------------------------------------------------------------------------------------------------
resource "azurerm_storage_table" "tables" {
  count              = var.enabled ? length(var.tables) : 0
  name               = var.tables[count.index]
  storage_account_id = azurerm_storage_account.storage[0].id
}

##---------------------------------------------------------------------------------------------------------
## Storage Queue - Creates an Azure Storage Queue within the storage account to support asynchronous
## message-based communication between application components.
##---------------------------------------------------------------------------------------------------------
resource "azurerm_storage_queue" "queues" {
  count              = var.enabled && var.enable_queue ? length(var.queues) : 0
  name               = var.queues[count.index]
  storage_account_id = azurerm_storage_account.storage[0].id
}

##-------------------------------------------------------------------------------------------------------
## Storage Management Policy - Defines lifecycle management rules for blob data within the storage
## account, helping automate data retention, cost optimization, and compliance.
##-------------------------------------------------------------------------------------------------------
resource "azurerm_storage_management_policy" "lifecycle_management" {
  count              = local.create_storage_mgmt_policy ? 1 : 0
  storage_account_id = azurerm_storage_account.storage[0].id


  dynamic "rule" {
    for_each = var.management_policy
    iterator = it
    content {
      name    = coalesce(it.value.name, "rule${it.key}")
      enabled = true
      filters {
        prefix_match = it.value.prefix_match
        blob_types   = it.value.blob_types
      }
      actions {
        base_blob {
          tier_to_cool_after_days_since_modification_greater_than        = it.value.tier_to_cool_after_days
          tier_to_archive_after_days_since_modification_greater_than     = it.value.tier_to_archive_after_days
          delete_after_days_since_modification_greater_than              = it.value.delete_after_days
          auto_tier_to_hot_from_cool_enabled                             = it.value.auto_tier_to_hot_from_cool_enabled
          delete_after_days_since_creation_greater_than                  = it.value.delete_after_days_since_creation_greater_than
          delete_after_days_since_last_access_time_greater_than          = it.value.delete_after_days_since_last_access_time_greater_than
          tier_to_archive_after_days_since_creation_greater_than         = it.value.tier_to_archive_after_days_since_creation_greater_than
          tier_to_archive_after_days_since_last_tier_change_greater_than = it.value.tier_to_archive_after_days_since_last_tier_change_greater_than
          tier_to_archive_after_days_since_last_access_time_greater_than = it.value.tier_to_archive_after_days_since_last_access_time_greater_than
          tier_to_cold_after_days_since_creation_greater_than            = it.value.tier_to_cold_after_days_since_creation_greater_than
          tier_to_cold_after_days_since_last_access_time_greater_than    = it.value.tier_to_cold_after_days_since_last_access_time_greater_than
          tier_to_cool_after_days_since_last_access_time_greater_than    = it.value.tier_to_cool_after_days_since_last_access_time_greater_than
        }
        dynamic "snapshot" {
          for_each = (it.value.snapshot_delete_after_days != null || it.value.tier_to_archive_after_days_since_last_tier_change_greater_than != null || it.value.tier_to_cold_after_days_since_creation_greater_than != null) ? [1] : []
          content {
            delete_after_days_since_creation_greater_than                  = it.value.snapshot_delete_after_days
            tier_to_archive_after_days_since_last_tier_change_greater_than = it.value.tier_to_archive_after_days_since_last_tier_change_greater_than
            tier_to_cold_after_days_since_creation_greater_than            = it.value.tier_to_cold_after_days_since_creation_greater_than
          }
        }
        dynamic "version" {
          for_each = (it.value.change_tier_to_archive_after_days_since_creation != null || it.value.change_tier_to_cool_after_days_since_creation != null || it.value.delete_after_days_since_creation != null) ? [1] : []
          content {
            change_tier_to_archive_after_days_since_creation = it.value.change_tier_to_archive_after_days_since_creation
            change_tier_to_cool_after_days_since_creation    = it.value.change_tier_to_cool_after_days_since_creation
            delete_after_days_since_creation                 = it.value.delete_after_days_since_creation
          }
        }
      }
    }
  }
}

##-----------------------------------------------------------------------------
## Private Endpoint - Create private endpoint for storage account.
##-----------------------------------------------------------------------------
resource "azurerm_private_endpoint" "pep" {
  for_each            = local.private_endpoints
  name                = var.resource_position_prefix ? format("pe-%s%s", azurerm_storage_account.storage[0].name, each.key == "blob" ? "" : "-${each.key}") : format("%s%s-pe", azurerm_storage_account.storage[0].name, each.key == "blob" ? "" : "-${each.key}")
  location            = var.location
  resource_group_name = var.resource_group_name
  subnet_id           = var.subnet_id
  tags                = module.labels.tags

  private_dns_zone_group {
    name                 = var.resource_position_prefix ? format("pdz-%s%s", local.name, each.key == "blob" ? "" : "-${each.key}") : format("%s%s-pdz", local.name, each.key == "blob" ? "" : "-${each.key}")
    private_dns_zone_ids = [each.value]
  }

  private_service_connection {
    name                           = var.resource_position_prefix ? format("psc-%s%s", local.name, each.key == "blob" ? "" : "-${each.key}") : format("%s%s-psc", local.name, each.key == "blob" ? "" : "-${each.key}")
    is_manual_connection           = false
    private_connection_resource_id = azurerm_storage_account.storage[0].id
    subresource_names              = [each.key]
  }
  lifecycle {
    ignore_changes = [
      tags,
    ]
  }
}

# count -> for_each: existing blob PE keeps its state, no recreate.
moved {
  from = azurerm_private_endpoint.pep[0]
  to   = azurerm_private_endpoint.pep["blob"]
}

##-----------------------------------------------------------------------------------------------------------------
## Monitor Diagnostic Setting - Configures diagnostic logging and monitoring for the Storage Account, sending
## logs and metrics to an Azure Monitor Log Analytics workspace, Event Hub, or Storage Account.
##-----------------------------------------------------------------------------------------------------------------
resource "azurerm_monitor_diagnostic_setting" "storage" {
  count                          = var.enabled && var.enable_diagnostic ? 1 : 0
  name                           = var.resource_position_prefix ? format("amds-%s", local.name) : format("%s-amds", local.name)
  target_resource_id             = azurerm_storage_account.storage[0].id
  storage_account_id             = var.storage_account_id
  eventhub_name                  = var.eventhub_name
  eventhub_authorization_rule_id = var.eventhub_authorization_rule_id
  log_analytics_workspace_id     = var.log_analytics_workspace_id

  dynamic "enabled_metric" {
    for_each = var.metrics
    content {
      category = enabled_metric.value
    }
  }
}

##-----------------------------------------------------------------------------
## Monitor Diagnostic Setting - Create diagnostic setting for storage Data.
##-----------------------------------------------------------------------------
resource "azurerm_monitor_diagnostic_setting" "datastorage" {
  depends_on                     = [azurerm_storage_account.storage]
  count                          = local.create_monitor_diagnostic ? length(var.datastorages) : 0
  name                           = var.resource_position_prefix ? format("mdsd-%s", local.name) : format("%s-mdsd", local.name)
  storage_account_id             = var.storage_account_id
  target_resource_id             = "${azurerm_storage_account.storage[0].id}/${var.datastorages[count.index]}Services/default"
  eventhub_name                  = var.eventhub_name
  eventhub_authorization_rule_id = var.eventhub_authorization_rule_id
  log_analytics_workspace_id     = var.log_analytics_workspace_id

  dynamic "enabled_log" {
    for_each = var.logs
    content {
      category = enabled_log.value
    }
  }

  dynamic "enabled_metric" {
    for_each = var.metrics
    content {
      category = enabled_metric.value
    }
  }
}

##-----------------------------------------------------------------------------
## Monitor Diagnostic Setting - Create diagnostic setting for storage-nic.
##-----------------------------------------------------------------------------
resource "azurerm_monitor_diagnostic_setting" "storage_nic" {
  depends_on                     = [azurerm_private_endpoint.pep]
  count                          = local.create_monitor_diagnostic_nic ? 1 : 0
  name                           = var.resource_position_prefix ? format("nic-diag-sa-%s", local.name) : format("%s-nic-diag-sa", local.name)
  target_resource_id             = azurerm_private_endpoint.pep["blob"].network_interface[0].id
  storage_account_id             = var.storage_account_id
  eventhub_name                  = var.eventhub_name
  eventhub_authorization_rule_id = var.eventhub_authorization_rule_id
  log_analytics_workspace_id     = var.log_analytics_workspace_id
  log_analytics_destination_type = var.log_analytics_destination_type
  dynamic "enabled_metric" {
    for_each = var.nic_metrics
    content {
      category = enabled_metric.value
    }
  }

  lifecycle {
    ignore_changes = [log_analytics_destination_type]
  }
}

##-----------------------------------------------------------------------------
## Monitor Diagnostic Setting - Create diagnostic setting for storage blob.
##-----------------------------------------------------------------------------
resource "azurerm_monitor_diagnostic_setting" "storage_blob" {
  count                          = var.enabled && var.enable_blob_diagnostics ? 1 : 0
  name                           = var.resource_position_prefix ? format("blob-diag-%s", local.name) : format("%s-blob-diag", local.name)
  target_resource_id             = "${azurerm_storage_account.storage[0].id}/blobServices/default"
  storage_account_id             = var.storage_account_id
  eventhub_name                  = var.eventhub_name
  eventhub_authorization_rule_id = var.eventhub_authorization_rule_id
  log_analytics_workspace_id     = var.log_analytics_workspace_id

  dynamic "enabled_log" {
    for_each = var.blob_logs
    content {
      category = enabled_log.value
    }
  }

  dynamic "enabled_metric" {
    for_each = var.blob_metrics
    content {
      category = enabled_metric.value
    }
  }
}

##-----------------------------------------------------------------------------
## Monitor Diagnostic Setting - Create diagnostic setting for storage table.
##-----------------------------------------------------------------------------
resource "azurerm_monitor_diagnostic_setting" "storage_table" {
  count                          = var.enabled && var.enable_table_diagnostics ? 1 : 0
  name                           = var.resource_position_prefix ? format("table-diag-%s", local.name) : format("%s-table-diag", local.name)
  target_resource_id             = "${azurerm_storage_account.storage[0].id}/tableServices/default"
  storage_account_id             = var.storage_account_id
  eventhub_name                  = var.eventhub_name
  eventhub_authorization_rule_id = var.eventhub_authorization_rule_id
  log_analytics_workspace_id     = var.log_analytics_workspace_id

  dynamic "enabled_log" {
    for_each = var.table_logs
    content {
      category = enabled_log.value
    }
  }

  dynamic "enabled_metric" {
    for_each = var.table_metrics
    content {
      category = enabled_metric.value
    }
  }
}

##-----------------------------------------------------------------------------
## Monitor Diagnostic Setting - Create diagnostic setting for storage queue.
##-----------------------------------------------------------------------------
resource "azurerm_monitor_diagnostic_setting" "storage_queue" {
  count                          = var.enabled && var.enable_queue_diagnostics ? 1 : 0
  name                           = var.resource_position_prefix ? format("queue-diag-%s", local.name) : format("%s-queue-diag", local.name)
  target_resource_id             = "${azurerm_storage_account.storage[0].id}/queueServices/default"
  storage_account_id             = var.storage_account_id
  eventhub_name                  = var.eventhub_name
  eventhub_authorization_rule_id = var.eventhub_authorization_rule_id
  log_analytics_workspace_id     = var.log_analytics_workspace_id

  dynamic "enabled_log" {
    for_each = var.queue_logs
    content {
      category = enabled_log.value
    }
  }

  dynamic "enabled_metric" {
    for_each = var.queue_metrics
    content {
      category = enabled_metric.value
    }
  }
}

##-----------------------------------------------------------------------------
## Monitor Diagnostic Setting - Create diagnostic setting for storage file.
##-----------------------------------------------------------------------------
resource "azurerm_monitor_diagnostic_setting" "storage_file" {
  count                          = var.enabled && var.enable_file_diagnostics ? 1 : 0
  name                           = var.resource_position_prefix ? format("file-diag-%s", local.name) : format("%s-file-diag", local.name)
  target_resource_id             = "${azurerm_storage_account.storage[0].id}/fileServices/default"
  storage_account_id             = var.storage_account_id
  eventhub_name                  = var.eventhub_name
  eventhub_authorization_rule_id = var.eventhub_authorization_rule_id
  log_analytics_workspace_id     = var.log_analytics_workspace_id

  dynamic "enabled_log" {
    for_each = var.file_logs
    content {
      category = enabled_log.value
    }
  }

  dynamic "enabled_metric" {
    for_each = var.file_metrics
    content {
      category = enabled_metric.value
    }
  }
}

