##
# (c) 2021-2026
#     Cloud Ops Works LLC - https://cloudops.works/
#     Find us on:
#       GitHub: https://github.com/cloudopsworks
#       WebSite: https://cloudops.works
#     Distributed Under Apache v2.0 License
#

mock_provider "azurerm" {
  mock_data "azurerm_key_vault" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/test-rg/providers/Microsoft.KeyVault/vaults/test-vault"
    }
  }
}

mock_provider "mongodbatlas" {
  mock_data "mongodbatlas_advanced_cluster" {
    defaults = {
      connection_strings = {
        standard         = "mongodb://localhost/?replicaSet=mock"
        standard_srv     = "mongodb+srv://localhost/?replicaSet=mock"
        private          = ""
        private_srv      = ""
        private_endpoint = []
      }
    }
  }
}

mock_provider "random" {}
mock_provider "time" {}

variables {
  name_prefix                   = "db"
  project_id                    = "123456789012345678901234"
  project_name                  = "Test"
  key_vault_name                = "test-vault"
  key_vault_resource_group_name = "test-rg"
  spoke_def                     = "005"
  org = {
    organization_name = "example"
    organization_unit = "Operations"
    environment_name  = "QA"
    environment_type  = "te-st"
  }
  users = {
    app = {
      roles = [{ role_name = "read", database_name = "test" }]
      connection_strings = {
        enabled = true
        cluster = "test-cluster"
      }
    }
    explicit = {
      name_prefix = null
      username    = "existing-name"
      roles       = [{ role_name = "read", database_name = "test" }]
      connection_strings = {
        enabled = true
        cluster = "test-cluster"
      }
    }
    prefixed = {
      name_prefix = "custom"
      roles       = [{ role_name = "read", database_name = "test" }]
      connection_strings = {
        enabled = true
        cluster = "test-cluster"
      }
    }
  }
}

run "default_region_preserves_names" {
  command = plan

  assert {
    condition = (
      output.users.app.username == "db-ope-qa-test-005--app" &&
      output.users.explicit.username == "existing-name" &&
      output.users.prefixed.username == "custom-ope-qa-test-005--prefixed"
    )
    error_message = "Existing implicit, explicit, and per-user-prefix Atlas identities must not change."
  }

  assert {
    condition = (
      azurerm_key_vault_secret.atlas_cred["app"].tags["mongodb-username"] == "db-ope-qa-test-005--app" &&
      azurerm_key_vault_secret.atlas_conn_string["app"].tags["mongodb-username"] == "db-ope-qa-test-005--app"
    )
    error_message = "Existing Atlas usernames in Azure Key Vault tags must not change."
  }
}

run "valid_legacy_region_preserves_names" {
  command = plan

  variables {
    region = "ABC-Central-123"
  }

  assert {
    condition = (
      output.users.app.username == "db-ope-qa-test-005-abcce123-app" &&
      output.users.explicit.username == "existing-name" &&
      output.users.prefixed.username == "custom-ope-qa-test-005-abcce123-prefixed"
    )
    error_message = "The legacy first and third region components must not be truncated."
  }
}

run "azure_region_supported_by_current_child" {
  command = plan

  variables {
    region = "eastus2"
  }

  assert {
    condition = (
      output.users.app.username == "db-ope-qa-test-005-e-app" &&
      output.users.explicit.username == "existing-name" &&
      output.users.prefixed.username == "custom-ope-qa-test-005-e-prefixed"
    )
    error_message = "Azure region names without a legacy implicit format must use the current child format."
  }
}
