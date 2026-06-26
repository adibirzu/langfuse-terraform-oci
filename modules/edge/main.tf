locals { allowlist_configured = length(var.public_allowed_cidrs) > 0 }

resource "terraform_data" "public_edge_guard" {
  input = local.allowlist_configured
  lifecycle {
    precondition {
      condition     = local.allowlist_configured && var.enable_waf && var.enable_oidc
      error_message = "Public edge requires public_allowed_cidrs, WAF, and OIDC. Keep public_ingress_enabled=false for private-only deployments."
    }
  }
}
