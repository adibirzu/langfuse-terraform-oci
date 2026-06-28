# Security Model

Private deployment is the default. Public edge is rejected unless `public_allowed_cidrs` is non-empty and both WAF and OIDC remain enabled. Terraform outputs intentionally avoid passwords, HMAC keys, kubeconfig data, Langfuse API keys, and database credentials.

Do not commit OCIDs, public or private topology, tenancy namespaces, API key fingerprints, HMAC secrets, or real endpoints. Run `scripts/redact-gate.sh` before packaging or committing.

## OKE Workload Identity

Langfuse web and worker pods use the explicit `langfuse` service account in the
`langfuse` namespace. On an enhanced OKE cluster, the tenancy administrator
must bind that workload identity to the project bucket with a policy maintained
outside this repository. Scope the policy to the workload principal type,
namespace, service account, cluster placeholder, and approved bucket; do not
grant bucket-management permissions or use HMAC credentials. Validate native
Object Storage reads and writes for the `events/`, `exports/`, and `media/`
prefixes from inside the workload before release.
