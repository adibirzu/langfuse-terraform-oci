output "bucket_name" { value = oci_objectstorage_bucket.this.name }
output "namespace" { value = data.oci_objectstorage_namespace.this.namespace }
