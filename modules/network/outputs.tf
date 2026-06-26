output "vcn_id" { value = one(oci_core_vcn.this[*].id) }
output "oke_subnet_id" { value = one(oci_core_subnet.oke[*].id) }
output "data_subnet_id" { value = one(oci_core_subnet.data[*].id) }
output "edge_subnet_id" { value = one(oci_core_subnet.edge[*].id) }
output "smoke_vm_subnet_id" { value = one(oci_core_subnet.smoke[*].id) }
output "oke_nsg_id" { value = oci_core_network_security_group.oke.id }
output "data_nsg_id" { value = oci_core_network_security_group.data.id }
output "smoke_nsg_id" { value = oci_core_network_security_group.smoke.id }
