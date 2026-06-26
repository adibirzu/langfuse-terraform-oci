output "private_endpoint" { value = oci_redis_redis_cluster.this.primary_endpoint_ip_address }
output "port" { value = 6379 }
