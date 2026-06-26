# Troubleshooting

- Private OKE API access requires an in-VCN runner or Resource Manager private endpoint path.
- If Langfuse REST queries return 400, check page size and date format first: use `limit <= 100` and timestamps like `2026-04-22T12:00:00.000000Z`.
- If object writes fail, check Object Storage auth and bucket policy; do not fall back to MinIO for production.
- If ingress remains pending, confirm a managed node pool exists and the pod network option matches the cluster CNI.
