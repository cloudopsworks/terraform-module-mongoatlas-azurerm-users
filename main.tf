##
# (c) 2021-2026
#     Cloud Ops Works LLC - https://cloudops.works/
#     Find us on:
#       GitHub: https://github.com/cloudopsworks
#       WebSite: https://cloudops.works
#     Distributed Under Apache v2.0 License
#

locals {
  # Keep pre-upgrade Atlas identities for every region the legacy child could evaluate.
  # A blank region contributed its separator, even though it contributed no characters.
  legacy_atlas_region_parts = split("-", var.region)
  legacy_atlas_region = var.region == "" ? "" : try(format("%s%s%s",
    lower(local.legacy_atlas_region_parts[0]),
    lower(substr(local.legacy_atlas_region_parts[1], 0, 2)),
    lower(local.legacy_atlas_region_parts[2]),
  ), null)
  atlas_identity_prefix = format("%s-%s-%s-%s",
    substr(lower(var.org.organization_unit), 0, 3),
    substr(lower(var.org.environment_name), 0, 3),
    substr(lower(replace(var.org.environment_type, "-", "")), 0, 4),
    var.spoke_def,
  )
  atlas_users = {
    for key, user in var.users : key => merge(local.legacy_atlas_region == null || can(user.username) ? {} : {
      username = format("%s-%s-%s-%s", try(user.name_prefix, var.name_prefix), local.atlas_identity_prefix, local.legacy_atlas_region, key)
    }, user)
  }
}

module "mongoatlas_users" {
  source = "git::https://github.com/cloudopsworks/terraform-module-mongoatlas-users.git?ref=v1.4.10"

  is_hub     = var.is_hub
  spoke_def  = var.spoke_def
  org        = var.org
  extra_tags = var.extra_tags

  name_prefix                 = var.name_prefix
  project_id                  = var.project_id
  project_name                = var.project_name
  users                       = local.atlas_users
  hoop                        = var.hoop
  force_reset                 = var.force_reset
  password_rotation_period    = var.password_rotation_period
  region                      = var.region
  password_externally_managed = true
}
