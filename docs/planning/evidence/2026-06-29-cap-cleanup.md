# CAP cleanup evidence — 2026-06-29

## Scope

Read-only OCI Resource Search identified three isolated test ownership markers:

- A Resource Manager-owned Terraform test stack.
- A tagged E2E OKE network and Object Storage deployment.
- A separately tagged authentication-probe VCN.

All values used to identify resources were kept local. This record intentionally
contains no tenancy, compartment, stack, resource, bucket, profile, endpoint,
or identifier values.

## Actions and outcomes

| Action | Result |
| --- | --- |
| Resource Manager destroy job | Terminal `SUCCEEDED` |
| Tagged E2E Object Storage bucket | Removed; no objects were present |
| Tagged E2E subnets, routes, gateways, NSGs, and custom security list | Removed in dependency order |
| Tagged E2E VCN | Removed after dependent resources completed deletion |
| Tagged auth-probe VCN | Removed |
| Final tag-scoped Resource Search | Zero active resources for all three ownership markers |

OCI-managed Vault, key, and secret objects that had already entered scheduled
deletion were treated as pending lifecycle work, not active stack resources.

## Verification

- The original diagnostic VCN-name search returned no result.
- Each final ownership-marker inventory returned an empty active-resource list.
- No resource outside the reviewed Resource Manager stack or explicit test tags
  was modified.
