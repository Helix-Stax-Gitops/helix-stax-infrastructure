# ============================================================
# Stack: cloudflare-tunnel-routes — Outputs
# ============================================================

output "tunnel_id" {
  description = "Cloudflare Tunnel ID"
  value       = var.tunnel_id
}

output "tunnel_config_version" {
  description = "Current tunnel configuration version (from API)"
  value       = cloudflare_tunnel_config.apps_cluster.id
}

output "dns_record_ids" {
  description = "DNS record IDs for each apps cluster service (use for tofu import)"
  value = {
    for k, r in cloudflare_record.apps_cluster : k => {
      id       = r.id
      hostname = "${r.name}.helixstax.net"
      cname    = r.value
    }
  }
  sensitive = false
}

output "access_app_ids" {
  description = "CF Access application IDs for admin-gated services"
  value = {
    for k, app in cloudflare_access_application.admin_gated : k => {
      id     = app.id
      domain = app.domain
      name   = app.name
    }
  }
}

output "ingress_rules_summary" {
  description = "Summary of tunnel ingress rules configured"
  value = concat(
    var.preserve_gitlab_routes ? [
      "platform.helixstax.net -> http://127.0.0.1:80 (GitLab, loopback)",
      "registry.platform.helixstax.net -> http://127.0.0.1:5050 (GitLab registry, loopback)",
    ] : [],
    [
      for k, v in var.apps_cluster_services :
      "${v.subdomain}.helixstax.net -> Kong edge proxy [${v.admin_gated ? "Access-gated" : "public"}]"
    ],
    ["(catch-all) -> http_status:404"]
  )
}

# ============================================================
# Import commands (run these ONCE after stack creation
# to bring existing imperatively-created resources under Tofu management)
# ============================================================
output "import_commands" {
  description = "tofu import commands for existing resources created on 2026-04-21"
  sensitive   = false
  value = <<-EOT
    # Tunnel configuration
    tofu import cloudflare_tunnel_config.apps_cluster "$CLOUDFLARE_ACCOUNT_ID/${var.tunnel_id}"

    # DNS records (created 2026-04-21)
    tofu import 'cloudflare_record.apps_cluster["argocd"]'        "$CLOUDFLARE_ZONE_ID_NET/bfb426fc666eb7b723f5f1e487d9f3fa"
    tofu import 'cloudflare_record.apps_cluster["grafana"]'       "$CLOUDFLARE_ZONE_ID_NET/3b73d22e6343f7e05a4da25bec6ec13e"
    tofu import 'cloudflare_record.apps_cluster["alertmanager"]'  "$CLOUDFLARE_ZONE_ID_NET/730da6cad47243e08dafed9ffe04535e"
    tofu import 'cloudflare_record.apps_cluster["prometheus"]'    "$CLOUDFLARE_ZONE_ID_NET/492210653a7e9116c6500ca393ee42a6"
    tofu import 'cloudflare_record.apps_cluster["loki"]'          "$CLOUDFLARE_ZONE_ID_NET/6cf4530c56cf741bb744e6a260c3d079"
    tofu import 'cloudflare_record.apps_cluster["kong-admin"]'    "$CLOUDFLARE_ZONE_ID_NET/e7d6bcfb5a694f68011a516e54b8c1a8"
    tofu import 'cloudflare_record.apps_cluster["id"]'            "$CLOUDFLARE_ZONE_ID_NET/d7a927f8ca91ad952db6fb641aeabc87"
    tofu import 'cloudflare_record.apps_cluster["rocketchat"]'    "$CLOUDFLARE_ZONE_ID_NET/300e822c4bfc514eb20b076680d42615"

    # CF Access applications (created 2026-04-21)
    tofu import 'cloudflare_access_application.admin_gated["argocd"]'       "$CLOUDFLARE_ACCOUNT_ID/fbbc2442-0d82-466e-8e64-fce20743f176"
    tofu import 'cloudflare_access_application.admin_gated["grafana"]'      "$CLOUDFLARE_ACCOUNT_ID/128857d6-ace4-4db3-8d7a-1d83b1dc797d"
    tofu import 'cloudflare_access_application.admin_gated["alertmanager"]' "$CLOUDFLARE_ACCOUNT_ID/e603d594-eae2-4c98-8b24-b1242ce0a728"
    tofu import 'cloudflare_access_application.admin_gated["prometheus"]'   "$CLOUDFLARE_ACCOUNT_ID/da39fe43-d17b-44fa-9bd5-f146588efefc"
    tofu import 'cloudflare_access_application.admin_gated["loki"]'         "$CLOUDFLARE_ACCOUNT_ID/d752365d-28e5-44d8-8ccc-5df7aa0b6f80"
    tofu import 'cloudflare_access_application.admin_gated["kong-admin"]'   "$CLOUDFLARE_ACCOUNT_ID/0e36ecc4-32c2-440f-92a1-b3565451d9e7"
  EOT
}
