# ===================================================================
# CLOUD RUN
# ===================================================================
# Cloud Run services of each environment, in the lab project, and the roles
# granted on them, from YAML. Private by design: no invoker role is ever
# granted, so only the project owner can open a service, through
# `gcloud run services proxy` (ADR-0002). Terraform owns the configuration;
# the pipeline only deploys each new image (ADR-0008).
#
# YAML structure (settings/environments/<environment>.yaml):
#   services:
#     <service_key>:                     # Named <base_name>-<key><name_suffix>
#       image: "<registry>/<image>"      # First image; ignored after the first deploy
#       service_account: "$service_accounts:<environment>/<key>"  # Runtime identity
#       memory: "256Mi"
#       max_instances: 1
#       iam:                             # Roles granted on this service. Default {}
#         <role>: ["$service_accounts:<key>"]
locals {
  # Every service with its defaults resolved, keyed <environment>/<key>
  run_services = merge([
    for environment_key, environment in local.environments : {
      for service_key, service in try(environment.services, {}) :
      "${environment_key}/${service_key}" => {
        name                  = "${local.settings.base_name}-${service_key}${environment.name_suffix}"
        image                 = service.image
        service_account_email = trimprefix(local.member_by_reference[service.service_account], "serviceAccount:")
        memory                = service.memory
        max_instances         = service.max_instances
        iam                   = try(service.iam, {})
        labels                = local.labels_by_environment[environment_key]
      }
    }
  ]...)

  # Roles granted on each service, one entry per service and role
  _run_service_role_grants = flatten([
    for service_key, service in local.run_services : [
      for role, members in service.iam :
      { service_key = service_key, role = role, members = members }
    ]
  ])

  # One grant per service, role and member, keyed <service>/<role>/<reference>
  run_service_iam_members = merge([
    for role_grant in local._run_service_role_grants : {
      for member in role_grant.members :
      "${role_grant.service_key}/${role_grant.role}/${member}" => {
        service_key = role_grant.service_key
        role        = role_grant.role
        member      = local.member_by_reference[member]
      }
    }
  ]...)
}

resource "google_cloud_run_v2_service" "service" {
  for_each = local.run_services

  project  = local.settings.projects.lab.id
  name     = each.value.name
  location = local.settings.region_name
  labels   = each.value.labels

  # Reachable URL, but every request needs an identity with run.invoker
  ingress = "INGRESS_TRAFFIC_ALL"

  # A lab service: recreating it loses nothing
  deletion_protection = false

  template {
    service_account = each.value.service_account_email

    # Zero instances while idle, so it costs nothing; never more than max_instances
    scaling {
      min_instance_count = 0
      max_instance_count = each.value.max_instances
    }

    containers {
      image = each.value.image

      ports {
        name           = "http1"
        container_port = 8080
      }

      resources {
        limits = {
          cpu    = "1"
          memory = each.value.memory
        }
        cpu_idle = true # CPU billed only while a request is served
      }
    }
  }

  lifecycle {
    # The pipeline deploys each image, and gcloud stamps its own name and version
    ignore_changes = [
      template[0].containers[0].image,
      client,
      client_version,
    ]
  }
}

resource "google_cloud_run_v2_service_iam_member" "grant" {
  for_each = local.run_service_iam_members

  project  = local.settings.projects.lab.id
  location = google_cloud_run_v2_service.service[each.value.service_key].location
  name     = google_cloud_run_v2_service.service[each.value.service_key].name
  role     = each.value.role
  member   = each.value.member
}
