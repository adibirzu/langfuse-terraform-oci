# Legacy Deployment Migration Notes

This project does not import legacy deployments automatically. Older demo environments have historically used in-cluster Postgres, a public LoadBalancer service, and manual API key setup. For a production OCI deployment, create a fresh Langfuse v3 environment and migrate only reviewed data.

Use `scripts/discover-legacy-deployment.sh` for a redacted inventory report. It performs no Terraform imports and no mutations.
