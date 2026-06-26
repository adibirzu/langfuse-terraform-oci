# Operations

Health checks include `/api/public/health?failIfDatabaseUnavailable=true`, `/api/public/ready`, worker health, ClickHouse queryability, Object Storage prefix writes for `events/`, `exports/`, and `media/`, and Langfuse REST traces queries with `limit <= 100` and Z-suffix timestamps.
