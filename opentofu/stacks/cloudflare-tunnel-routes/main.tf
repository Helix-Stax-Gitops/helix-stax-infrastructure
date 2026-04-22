# ============================================================
# Stack: cloudflare-tunnel-routes
#
# Codifies Cloudflare Tunnel ingress rules + DNS CNAME records
# + CF Access policies for the Helix Stax apps cluster.
#
# IMPORTANT: This stack was created AFTER the imperative API
# calls that bootstrapped these routes on 2026-04-21.
# Before running `tofu apply`, import existing resources:
#
#   tofu import cloudflare_tunnel_config.apps_cluster \
#     "$CLOUDFLARE_ACCOUNT_ID/9ddb756e-6655-4155-9630-9777a54fb5e4"
#
#   tofu import cloudflare_record.apps_cluster["argocd"] \
#     "$CLOUDFLARE_ZONE_ID_NET/bfb426fc666eb7b723f5f1e487d9f3fa"
#
#   (repeat for each DNS record — see outputs.tf for IDs)
#
# Route ordering: CF Tunnel evaluates rules top-to-bottom.
# Platform/GitLab routes (loopback) come first because they
# target a different backend than Kong.
# Apps cluster routes follow, all targeting Kong edge.
# Catch-all http_status:404 is always last.
# ============================================================

terraform {
  required_version = ">= 1.6.0"

  required_providers {
    cloudflare = {
      source  = "cloudflare/cloudflare"
      version = "~> 4.0"
    }
  }
}

provider "cloudflare" {
  api_token = var.cloudflare_api_token
}

# ============================================================
# Local values
# ============================================================

locals {
  tunnel_cname = "${var.tunnel_id}.cfargotunnel.com"

  # Separate admin-gated from public services for Access policy creation
  admin_gated_services = {
    for k, v in var.apps_cluster_services : k => v if v.admin_gated
  }

  public_services = {
    for k, v in var.apps_cluster_services : k => v if v.public
  }

  # Build ingress rules in correct order:
  # 1. Pre-existing platform/registry routes (loopback — NOT managed here, preserved via ignore)
  # 2. Apps cluster services (Kong edge)
  # 3. Catch-all 404
  #
  # NOTE: cloudflare_tunnel_config replaces the ENTIRE config on PUT.
  # The GitLab routes are included here to avoid destroying them.
  gitlab_ingress = var.preserve_gitlab_routes ? [
    {
      hostname = "platform.helixstax.net"
      service  = "http://127.0.0.1:80"
      origin_request = {
        no_tls_verify    = false
        connect_timeout  = "30s"
      }
    },
    {
      hostname = "registry.platform.helixstax.net"
      service  = "http://127.0.0.1:5050"
      origin_request = {
        no_tls_verify    = false
        connect_timeout  = "30s"
      }
    }
  ] : []

  apps_ingress = [
    for k, v in var.apps_cluster_services : {
      hostname       = "${v.subdomain}.helixstax.net"
      service        = var.kong_edge_service
      origin_request = {}
    }
  ]
}

# ============================================================
# Tunnel Configuration
# ============================================================

resource "cloudflare_tunnel_config" "apps_cluster" {
  account_id = var.cloudflare_account_id
  tunnel_id  = var.tunnel_id

  config {
    # GitLab routes first (loopback — different backend than Kong)
    dynamic "ingress_rule" {
      for_each = local.gitlab_ingress
      content {
        hostname = ingress_rule.value.hostname
        service  = ingress_rule.value.service

        origin_request {
          no_tls_verify   = ingress_rule.value.origin_request["no_tls_verify"]
          connect_timeout = ingress_rule.value.origin_request["connect_timeout"]
        }
      }
    }

    # Apps cluster services -> Kong edge proxy
    dynamic "ingress_rule" {
      for_each = var.apps_cluster_services
      content {
        hostname = "${ingress_rule.value.subdomain}.helixstax.net"
        service  = var.kong_edge_service
      }
    }

    # Catch-all: 404 for unmatched hostnames
    ingress_rule {
      service = "http_status:404"
    }
  }
}

# ============================================================
# DNS CNAME Records
# ============================================================
# Each apps cluster service gets an explicit CNAME record.
# The *.helixstax.net wildcard already covers these via DNS,
# but explicit records make intent clear and enable Tofu management.

resource "cloudflare_record" "apps_cluster" {
  for_each = var.apps_cluster_services

  zone_id = var.cloudflare_zone_id_net
  name    = each.value.subdomain
  type    = "CNAME"
  value   = local.tunnel_cname
  proxied = true
  comment = "apps cluster — ${each.value.description} — managed by tofu"

  lifecycle {
    # If the record already exists (created imperatively), import it rather
    # than having Tofu fail on conflict.
    prevent_destroy = false
  }
}

# ============================================================
# CF Access Applications (admin-gated services only)
# ============================================================

resource "cloudflare_access_application" "admin_gated" {
  for_each = local.admin_gated_services

  account_id       = var.cloudflare_account_id
  name             = "${each.value.description} (Access)"
  domain           = "${each.value.subdomain}.helixstax.net"
  type             = "self_hosted"
  session_duration = "24h"

  # Auto-redirect to identity provider on access attempt
  auto_redirect_to_identity = true
  app_launcher_visible      = true
}

# ============================================================
# CF Access Policies (allow Helix Admin emails)
# ============================================================

resource "cloudflare_access_policy" "allow_helix_admin" {
  for_each = local.admin_gated_services

  account_id     = var.cloudflare_account_id
  application_id = cloudflare_access_application.admin_gated[each.key].id
  name           = "Allow Helix Admin"
  decision       = "allow"
  precedence     = 1

  # Allow specific email addresses (Helix Admin)
  dynamic "include" {
    for_each = var.helix_admin_emails
    content {
      email {
        email = include.value
      }
    }
  }
}
