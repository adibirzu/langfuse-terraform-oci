# IAM module

Keep tenancy-wide statements out of this module; project bootstrap creates the
compartment guardrails first. For Langfuse OKE Workload Identity, grant Object
Storage access outside Terraform to the exact cluster, `langfuse` namespace,
and `langfuse` service account. Use placeholders in runbooks and never commit
the tenancy, cluster, bucket, or namespace identifiers.
