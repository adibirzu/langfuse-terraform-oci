# Security Model

Private deployment is the default. Public edge is rejected unless `public_allowed_cidrs` is non-empty and both WAF and OIDC remain enabled. Terraform outputs intentionally avoid passwords, HMAC keys, kubeconfig data, Langfuse API keys, and database credentials.

Do not commit OCIDs, public or private topology, tenancy namespaces, API key fingerprints, HMAC secrets, or real endpoints. Run `scripts/redact-gate.sh` before packaging or committing.
