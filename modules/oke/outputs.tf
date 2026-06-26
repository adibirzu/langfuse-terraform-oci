output "cluster_name" { value = oci_containerengine_cluster.this.name }
output "cluster_id" {
  value     = oci_containerengine_cluster.this.id
  sensitive = true
}
