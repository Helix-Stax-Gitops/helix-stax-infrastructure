# ============================================================
# Stack: cloudflare-tunnel-routes
#
# Variables for Cloudflare Tunnel ingress rules and DNS records
# for the Helix Stax apps cluster (Phase 3+).
# ============================================================

variable "cloudflare_api_token" {
  description = "Cloudflare API token with Tunnel Edit + DNS Edit permissions (CLOUDFLARE_TOKEN_ADMIN or CLOUDFLARE_TOKEN_EDGE)"
  type        = string
  sensitive   = true
}

variable "cloudflare_account_id" {
  description = "Cloudflare account ID"
  type        = string
  sensitive   = true
}

variable "cloudflare_zone_id_net" {
  description = "Cloudflare zone ID for helixstax.net"
  type        = string
  sensitive   = true
}

variable "tunnel_id" {
  description = "Cloudflare Tunnel ID (helix-hub-tunnel)"
  type        = string
  default     = "9ddb756e-6655-4155-9630-9777a54fb5e4"
}

# ---- Kong edge service (Phase 3 apps cluster backend) -------
# This is the target for all apps cluster services.
# When Phase 3 cloudflared comes up, it will forward these
# hostnames to Kong, which routes to the appropriate K8s service.
variable "kong_edge_service" {
  description = "Kong edge proxy internal K8s service URL"
  type        = string
  default     = "http://kong-edge-proxy.platform-kong-edge.svc.cluster.local:80"
}

# ---- Apps cluster services ----------------------------------
# Map of subdomain -> configuration for each apps cluster service.
# admin_gated: true = CF Access policy applied (Helix Admin only)
# public: true = no CF Access policy (service has own auth)
variable "apps_cluster_services" {
  description = "Apps cluster services to wire through the tunnel"
  type = map(object({
    subdomain   = string
    admin_gated = bool
    public      = bool
    deployed    = bool   # false = service not yet deployed, wired anyway (502 until live)
    description = string
  }))
  default = {
    argocd = {
      subdomain   = "argocd"
      admin_gated = true
      public      = false
      deployed    = false
      description = "ArgoCD GitOps UI"
    }
    grafana = {
      subdomain   = "grafana"
      admin_gated = true
      public      = false
      deployed    = false
      description = "Grafana monitoring dashboards"
    }
    alertmanager = {
      subdomain   = "alertmanager"
      admin_gated = true
      public      = false
      deployed    = false
      description = "Prometheus Alertmanager UI"
    }
    prometheus = {
      subdomain   = "prometheus"
      admin_gated = true
      public      = false
      deployed    = false
      description = "Prometheus metrics UI"
    }
    loki = {
      subdomain   = "loki"
      admin_gated = true
      public      = false
      deployed    = false
      description = "Loki log query frontend"
    }
    kong-admin = {
      subdomain   = "kong-admin"
      admin_gated = true
      public      = false
      deployed    = false
      description = "Kong Admin API (Access-gated, not for clients)"
    }
    id = {
      subdomain   = "id"
      admin_gated = false
      public      = true
      deployed    = false
      description = "Zitadel identity provider (has own auth)"
    }
    rocketchat = {
      subdomain   = "rocketchat"
      admin_gated = false
      public      = true
      deployed    = false
      description = "Rocket.Chat team messaging (has own auth)"
    }
    postiz = {
      subdomain   = "postiz"
      admin_gated = false
      public      = true
      deployed    = false
      description = "Postiz social media scheduler (has own auth)"
    }
  }
}

# ---- Helix Admin email addresses ----------------------------
variable "helix_admin_emails" {
  description = "Email addresses allowed through CF Access for admin-gated services"
  type        = list(string)
  default     = ["admin@helixstax.com", "contact@wakeemwilliams.com"]
}

# ---- Pre-existing tunnel routes to preserve -----------------
# These routes were created before this stack existed.
# They are preserved in the tunnel config but NOT managed here.
# Import them separately if you want Tofu to manage them.
variable "preserve_gitlab_routes" {
  description = "Whether to preserve existing GitLab/registry tunnel routes"
  type        = bool
  default     = true
}
